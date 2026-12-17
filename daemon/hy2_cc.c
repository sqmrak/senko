/* ngtcp2 1.25 has no public custom congestion controller hook. keep its
   private layout here and use the same headers as scripts/build_quic.sh */
#include "ngtcp2_conn.h"
#include <ngtcp2/version.h>
#include "core/hy2_brutal.h"

#if NGTCP2_VERSION_NUM != 0x011900
#error review the ngtcp2 congestion callbacks before changing versions
#endif

hy2_brutal_t *hy2_brutal_state(void *engine);

static void update_window(ngtcp2_conn_stat *stat, double rate) {
    double window = 2.0 * rate * (double)stat->smoothed_rtt / NGTCP2_SECONDS;
    if (window < stat->max_tx_udp_payload_size) window = stat->max_tx_udp_payload_size;
    stat->cwnd = window > UINT32_MAX ? UINT32_MAX : (uint64_t)window;
    double interval = 1024.0 * NGTCP2_SECONDS / rate;
    stat->pacing_interval_m = interval < 1 ? 1 : (uint64_t)interval;
    size_t mtu = stat->max_tx_udp_payload_size;
    double quantum = rate / 1000;
    stat->send_quantum = quantum < mtu ? mtu : quantum > 10 * mtu ? 10 * mtu : (size_t)quantum;
}

static void sample(ngtcp2_cc *cc, ngtcp2_conn_stat *stat, ngtcp2_tstamp ts, int lost) {
    ngtcp2_conn *conn = (ngtcp2_conn *)((char *)cc - offsetof(ngtcp2_conn, cc));
    hy2_brutal_t *state = hy2_brutal_state(conn->user_data);
    update_window(stat, hy2_brutal_sample(state, ts / NGTCP2_SECONDS, lost));
}

static void acked(ngtcp2_cc *cc, ngtcp2_conn_stat *stat, const ngtcp2_cc_pkt *pkt, ngtcp2_tstamp ts) {
    (void)pkt;
    sample(cc, stat, ts, 0);
}

static void lost(ngtcp2_cc *cc, ngtcp2_conn_stat *stat, const ngtcp2_cc_pkt *pkt, ngtcp2_tstamp ts) {
    (void)pkt;
    sample(cc, stat, ts, 1);
}

void hy2_enable_brutal(ngtcp2_conn *conn, uint64_t rate) {
    conn->cc = (ngtcp2_cc){ .log = conn->cc.log, .on_pkt_acked = acked, .on_pkt_lost = lost };
    update_window(&conn->cstat, (double)rate);
}
