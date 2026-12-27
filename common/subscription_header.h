#ifndef SENKO_SUBSCRIPTION_HEADER_H
#define SENKO_SUBSCRIPTION_HEADER_H

#include <stddef.h>
#include <string.h>
#include <strings.h>

#define SENKO_SUB_HEADER_CAP 512
#define SENKO_DEFAULT_AGENT "Happ/3.26.1/ios"

typedef struct {
    const char *agent;
    size_t agent_len;
    const char *header;
} senko_sub_header_t;

/* SUBHDR stores one header. a tab, forbidden in either value, separates
   a leading user agent from an optional cookie or other panel header */
static inline int senko_sub_header_parse(const char *text, senko_sub_header_t *out) {
    senko_sub_header_t h = { NULL, 0, NULL };
    const char *line = text;
    while (line && *line) {
        const char *colon = strchr(line, ':');
        if (!colon || colon == line) return 0;
        for (const char *p = line; p < colon; ++p) {
            unsigned char c = (unsigned char)*p;
            if (c <= 0x20 || c >= 0x7f) return 0;
        }
        const char *end = colon + 1;
        while (*end && *end != '\t') {
            unsigned char c = (unsigned char)*end++;
            if (c < 0x20 || c == 0x7f) return 0;
        }
        if (colon - line != 10 || strncasecmp(line, "User-Agent", 10) != 0) {
            if (*end) return 0;
            h.header = line;
            break;
        }
        if (h.agent) return 0;
        h.agent = colon + 1;
        while (*h.agent == ' ') ++h.agent;
        h.agent_len = (size_t)(end - h.agent);
        if (!h.agent_len || (*end && !end[1])) return 0;
        line = *end ? end + 1 : NULL;
    }
    if (out) *out = h;
    return 1;
}

#endif
