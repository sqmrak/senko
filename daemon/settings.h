#ifndef SETTINGS_H
#define SETTINGS_H

#include <stddef.h>
#include <stdint.h>

#include "core/dns_msg.h"

#ifdef __cplusplus
extern "C" {
#endif

#define SETTINGS_DNS_UPSTREAM_MAX 64
#define SENKO_DEFAULT_SOCKS_PORT 11080
/* a phone that lost its carrier for good must stop redialling it, and five
   attempts already cover the 31 seconds of backoff a handover needs */
#define SENKO_DEFAULT_RECONNECT_ATTEMPTS 5

/* the longest key and value the control protocol carries in one SET */
#define SETTINGS_KEY_MAX   32
#define SETTINGS_VALUE_MAX 64

/* how the server list measures a ping. the first two carry a request through
   the server, tcp times the connect to the server port only */
typedef enum {
    SENKO_PING_PROXY_GET = 0,
    SENKO_PING_PROXY_HEAD,
    SENKO_PING_TCP
} senko_ping_method_t;

/* which backend the developer screen pinned. AUTO picks on its own, which is
   what every normal install runs */
typedef enum {
    SENKO_BACKEND_AUTO = 0,
    SENKO_BACKEND_CORE,
    SENKO_BACKEND_APP_PROXY,
    SENKO_BACKEND_UTUN
} senko_backend_force_t;

typedef struct {
    uint16_t socks_port;
    int      socks_public;
    char     dns_upstream[SETTINGS_DNS_UPSTREAM_MAX];
    dns_block_response_t block_response;
    /* what the daemon does on its own, with no client attached */
    int      auto_connect; /* redial the stored selection at startup */
    int      auto_reconnect; /* redial after the data path drops */
    int      reconnect_max_attempts; /* 0 retries until it works */
    int      sub_refresh_hours; /* 0 turns scheduled refreshes off */
    int      failover; /* walk the current section when a server will not come up */
    senko_ping_method_t ping_method; /* the list ping only, checks keep their own mode */

/* the developer overrides. they exist because the ladders below them choose
   silently, and a tester who cannot pin a rung cannot tell which one broke */
    senko_backend_force_t force_backend;
    int      sub_ignore_gating; /* take the panel's placeholder feed anyway */
    int      trace; /* per connection event lines on the daemon log */
} daemon_settings_t;

typedef enum {
    SETTINGS_OK        =  0,
    SETTINGS_ERR_KEY   = -1, /* a key this build does not know */
    SETTINGS_ERR_VALUE = -2  /* a known key with a value it cannot take */
} settings_status_t;

void daemon_settings_defaults(daemon_settings_t *s);

/* the word the control protocol and the config file use for a ping method */
const char *daemon_settings_ping_name(senko_ping_method_t method);

/* the word the control protocol and the config file use for a pinned backend */
const char *daemon_settings_backend_name(senko_backend_force_t forced);

/* the one place that maps a key to a field, shared by the config file and the
   control protocol so both accept exactly the same set */
settings_status_t daemon_settings_set(daemon_settings_t *s,
                                      const char *key, size_t key_len,
                                      const char *val, size_t val_len);

int daemon_settings_apply_line(daemon_settings_t *s, const char *line, size_t len);
void daemon_settings_apply_buf(daemon_settings_t *s, const char *buf, size_t len);
int daemon_settings_serialize(const daemon_settings_t *s, char *buf, size_t cap,
                              size_t *out_len);

#ifdef __cplusplus
}
#endif

#endif /* settings_h */
