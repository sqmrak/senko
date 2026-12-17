#ifndef SENKO_CLIPBOARD_H
#define SENKO_CLIPBOARD_H

#include <string.h>

/* a browser can copy a page title as text alongside the actual subscription url */
static inline int senko_clipboard_use_url(const char *text, const char *url) {
    if (!url || !strstr(url, "://")) return 0;
    if (!text || !*text) return 1;
    if (strpbrk(text, "\r\n") || strstr(text, "://")) return 0;
    return *text != '{' && *text != '[';
}

#endif
