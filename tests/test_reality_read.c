/* start after the handshake with private traffic keys on a local socket pair */
#include "reality_handshake.c"
#include "session.h"

#include <assert.h>

typedef struct {
    rh_conn_t conn;
    session_t session;
    int peer;
} fixture_t;

static const uint8_t uuid[16] = { 1, 2, 3, 4 };

static void setup(fixture_t *f, tls13_aead_t suite, int vision) {
    int fd[2];
    memset(f, 0, sizeof *f);
    assert(socketpair(AF_UNIX, SOCK_STREAM, 0, fd) == 0);
    assert(fcntl(fd[0], F_SETFL, O_NONBLOCK) == 0);
    f->peer = fd[1];
    f->conn.fd = fd[0];
    f->conn.aead = suite;
    f->conn.key_len = suite == TLS13_AEAD_AES128GCM ? 16 : 32;
    assert(session_init(&f->session, &transport_reality, &f->conn, VL_PROTO_VLESS,
                        uuid, vision ? "xtls-rprx-vision" : NULL, NULL, NULL) == SESS_OK);
    f->session.state = SESS_RELAY;
    f->session.u.vc.state = VC_ST_OPEN;
}

static void finish(fixture_t *f) {
    assert(close(f->peer) == 0);
    assert(close(f->conn.fd) == 0);
}

enum { VALID, BAD_TAG, BAD_HEADER };

static void send_record(fixture_t *f, uint8_t type, const uint8_t *data, size_t len, int fault) {
    rh_conn_t *c = &f->conn;
    uint8_t wire[128];
    size_t n = 0;
    assert(tls13_record_seal_suite(c->aead, c->s_app_key, c->s_app_iv, c->s_app_seq,
                                   type, data, len, wire, sizeof wire, &n) == TLS13_REC_OK);
    if (fault == BAD_TAG) wire[n - 1] ^= 1;
    if (fault == BAD_HEADER) wire[2] ^= 1;
    assert(write(f->peer, wire, 2) == 2);
    assert(session_pump_remote(&f->session) == SESS_OK);
    assert(write(f->peer, wire + 2, 5) == 5);
    assert(session_pump_remote(&f->session) == SESS_OK);
    assert(!c->read_plain);
    assert(write(f->peer, wire + 7, n - 7) == (ssize_t)(n - 7));
}

enum { PLAIN_VLESS, CONTINUE, END, UNFRAMED, KEY_UPDATE };

static void rejected(tls13_aead_t suite, int mode, int first, int fault) {
    fixture_t f;
    setup(&f, suite, mode != PLAIN_VLESS);
    uint8_t frame[22] = {0};
    memcpy(frame, uuid, sizeof uuid);
    frame[16] = mode == END ? VISION_CMD_END : VISION_CMD_CONTINUE;
    frame[18] = 1;
    frame[21] = 'a';
    if (mode == UNFRAMED) frame[0] ^= 1;
    if (!first) {
        send_record(&f, CT_APPDATA, frame, sizeof frame, VALID);
        assert(session_pump_remote(&f.session) == SESS_OK);
        assert(!f.conn.read_plain && !f.session.vision_downstream_direct);
        assert(f.conn.s_app_seq == 1);
        uint8_t out[sizeof frame];
        size_t n = session_take_client(&f.session, out, sizeof out);
        if (mode == PLAIN_VLESS || mode == UNFRAMED)
            assert(n == sizeof frame && !memcmp(out, frame, n));
        else
            assert(n == 1 && out[0] == 'a');
        if (mode == END) assert(f.session.vision_downstream_framing_done);
    }
    if (mode == KEY_UPDATE) {
        const uint8_t update[] = { HS_KEY_UPDATE, 0, 0, 1, 0 };
        send_record(&f, CT_HANDSHAKE, update, sizeof update, VALID);
        assert(session_pump_remote(&f.session) == SESS_OK);
        assert(f.conn.s_app_seq == 0);
    }
    uint64_t seq = f.conn.s_app_seq;
    frame[16] = VISION_CMD_DIRECT;
    send_record(&f, CT_APPDATA, frame, sizeof frame, fault);
    assert(session_pump_remote(&f.session) == SESS_ERR);
    assert(f.session.state == SESS_ERROR && f.session.to_client_len == 0);
    assert(!f.conn.read_plain && f.conn.rxoff == f.conn.rxlen && f.conn.s_app_seq == seq);
    finish(&f);
}

static void reject_plain_control(tls13_aead_t suite, uint8_t type) {
    fixture_t f;
    setup(&f, suite, 1);
    uint8_t wire[] = { type, 3, 3, 0, 2, 1, 0 };
    if (type == CT_CCS) wire[4] = 1;
    size_t len = 5 + wire[4];
    assert(write(f.peer, wire, len) == (ssize_t)len);
    assert(session_pump_remote(&f.session) == SESS_ERR);
    assert(f.session.state == SESS_ERROR && !f.conn.read_plain && !f.conn.s_app_seq);
    finish(&f);
}

static void direct(tls13_aead_t suite) {
    fixture_t f;
    setup(&f, suite, 1);
    uint8_t frame[22] = {0};
    memcpy(frame, uuid, sizeof uuid);
    frame[16] = VISION_CMD_DIRECT;
    frame[18] = 2;
    frame[21] = 0x41;
    send_record(&f, CT_APPDATA, frame, sizeof frame, VALID);
    assert(session_pump_remote(&f.session) == SESS_OK);
    assert(!f.conn.read_plain && f.session.to_client_len == 1);

    /* one free byte forces DIRECT and the authenticated tail into separate reads */
    const uint8_t tail[] = { 'B', 'a', 'b' };
    f.session.to_client_len = sizeof f.session.to_client - 1;
    send_record(&f, CT_APPDATA, tail, sizeof tail, VALID);
    assert(session_pump_remote(&f.session) == SESS_OK);
    assert(f.session.vision_downstream_direct && f.conn.read_plain && !f.conn.write_plain);
    assert(f.conn.rxlen - f.conn.rxoff == 2);
    uint8_t out[SESS_BUF];
    assert(session_take_client(&f.session, out, sizeof out) == sizeof out);
    assert(out[0] == 'A' && out[sizeof out - 1] == 'B');
    const uint8_t raw[] = { 0xff, 0, 0x17, 3, 1 };
    assert(write(f.peer, raw, 1) == 1);
    assert(transport_reality.read(&f.conn, out, 1) == 1 && out[0] == 'a');
    assert(transport_reality.read(&f.conn, out, sizeof out) == 1 && out[0] == 'b');
    assert(transport_reality.read(&f.conn, out, sizeof out) == 1 && out[0] == raw[0]);
    assert(transport_reality.read(&f.conn, out, sizeof out) == TRANSPORT_WANT_READ);
    assert(write(f.peer, raw + 1, 4) == 4);
    assert(transport_reality.read(&f.conn, out, sizeof out) == 4 && !memcmp(out, raw + 1, 4));
    assert(transport_reality.read(&f.conn, out, sizeof out) == TRANSPORT_WANT_READ);
    finish(&f);
}

int main(void) {
    const char *fallback = NULL;
    assert(fp_from_name("hellofirefox_120", &fallback) == TLS_FP_FIREFOX_120 && !fallback);
    assert(fp_from_name("firefox", &fallback) == TLS_FP_FIREFOX && !fallback);
    const tls13_aead_t suites[] = { TLS13_AEAD_AES128GCM, TLS13_AEAD_CHACHA20 };
    for (size_t i = 0; i < sizeof suites / sizeof suites[0]; ++i) {
        rejected(suites[i], PLAIN_VLESS, 1, BAD_TAG);
        rejected(suites[i], CONTINUE, 1, BAD_TAG);
        for (int mode = PLAIN_VLESS; mode <= KEY_UPDATE; ++mode)
            rejected(suites[i], mode, 0, BAD_TAG);
        rejected(suites[i], PLAIN_VLESS, 0, BAD_HEADER);
        reject_plain_control(suites[i], CT_ALERT);
        reject_plain_control(suites[i], CT_CCS);
        direct(suites[i]);
    }
    puts("all reality read checks passed");
    return 0;
}
