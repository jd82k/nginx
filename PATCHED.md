# nginx master, patched

This branch is nginx's development branch `master` at [8e0218bd](https://github.com/nginx/nginx/commit/8e0218bd) (version 1.31.12, not yet released) with the 122 fixes below: bug fixes waiting in nginx's pull requests, and a few of this fork's own for bugs reported in nginx's issues.
It is rebuilt every day from nginx's `master`, so it is force-pushed; each fix also has a branch of its own.

## Packages

Each build is a [release](https://github.com/jd82k/nginx/releases) with packages for every system nginx.org builds for (Debian, Ubuntu, RHEL and derivatives, SLES, Alpine, Amazon Linux; x86_64 and arm64), made with nginx's own packaging ([nginx/pkg-oss](https://github.com/nginx/pkg-oss)): the same files, paths, user, configure arguments and modules as nginx.org's packages, which they replace.
Versions are `1.31.12-0.patched<date>.g<commit>`, below nginx.org's `1.31.12-1`: stop your package manager from replacing them (for example `apt-mark hold nginx`).

On Debian and Ubuntu, a signed apt repository with the newest build (without the -dbg packages) keeps nginx up to date instead: first remove nginx.org's repository, whose versions are higher, then

```
curl -fsSL https://jd82k.github.io/nginx/nginx-fork.asc | gpg --dearmor -o /usr/share/keyrings/nginx-fork.gpg
. /etc/os-release
echo "deb [signed-by=/usr/share/keyrings/nginx-fork.gpg] https://jd82k.github.io/nginx/$ID $VERSION_CODENAME nginx" >/etc/apt/sources.list.d/nginx-fork.list
apt update && apt install nginx
```

The key's fingerprint is BE36D7F0A4ABBAF3AD08559B7A97578D9908CD3F.

Docker images, built the way [nginx/docker-nginx](https://github.com/nginx/docker-nginx) builds the official ones, from these packages: `ghcr.io/jd82k/nginx`, tags `latest`, `perl`, `otel`, `alpine`, `alpine-slim`, `alpine-perl`, `alpine-otel`, each also with `1.31.12-` in front.

## Fixes

- [QUIC: accept ACK frames with ECN counts instead of closing the connection](https://github.com/nginx/nginx/pull/949) (branch `fix/quic-ack-ecn-frames`)
- [QUIC: base the CUBIC window reduction on the congestion window, not the post-ACK bytes in flight](https://github.com/nginx/nginx/pull/2010) (branch `fix/quic-cubic-ssthresh-window`)
- [QUIC: let lost Initial/Handshake CRYPTO bypass a full congestion window to avoid handshake stalls](https://github.com/nginx/nginx/pull/1617) (branch `fix/quic-handshake-crypto-bypass-cwnd`)
- [QUIC: reset the RTT estimate when falling back to a backup path at another address](https://github.com/nginx/nginx/pull/2036) (branch `fix/quic-backup-path-rtt-reset`)
- [QUIC: detect PMTU black holes and rediscover the path MTU instead of stalling](https://github.com/nginx/nginx/pull/1901) (branch `fix/quic-pmtu-black-hole`)
- [QUIC: on EMSGSIZE after an ICMP too-big, resend at 1200 bytes and rediscover the MTU instead of closing](https://github.com/nginx/nginx/pull/1984) (branch `fix/quic-emsgsize-pmtu-restart`)
- [QUIC: set DF on IPv4 datagrams sent from dual-stack (ipv6only=off) listeners](https://github.com/nginx/nginx/pull/2007) (branch `fix/quic-dual-stack-ipv4-df`)
- [QUIC: close HTTP/3 connections when worker_shutdown_timeout expires](https://github.com/nginx/nginx/pull/2054) (branch `fix/quic-shutdown-timeout`)
- [HTTP, HTTP/2, QUIC: avoid unaligned reads and writes (undefined behaviour)](https://github.com/nginx/nginx/pull/1668) (branch `fix/unaligned-access-ub`)
- [HTTP/3: reject frame lengths that would be truncated on 32-bit platforms](https://github.com/nginx/nginx/pull/1621) (branch `fix/http3-frame-length-32bit`)
- [HTTP/3: reject empty header names (out-of-bounds read, forwarded as invalid header)](https://github.com/nginx/nginx/pull/2090) (branch `fix/http3-empty-header-name`)
- [HTTP/3: use the SNI-selected server's error_log for streams](https://github.com/nginx/nginx/pull/1844) (branch `fix/http3-stream-error-log`)
- [SSL: reject certificates that have no matching private key at configuration load](https://github.com/nginx/nginx/pull/541) (branch `fix/ssl-cert-key-mismatch`)
- [Mail: enforce "starttls only" for MAIL FROM when smtp_auth is none](https://github.com/nginx/nginx/pull/705) (branch `fix/mail-smtp-starttls-only-mail`)
- [Core: reset shared memory address on failed mmap and after unmapping (no munmap of MAP_FAILED)](https://github.com/nginx/nginx/pull/737) (branch `fix/shm-invalidate-addr`)
- [Core: fix master crash on reload when an unused dynamic module is still loaded](https://github.com/nginx/nginx/pull/998) (branch `fix/count-modules-unset-index`)
- [Configure: exit with status 0 on --help](https://github.com/nginx/nginx/pull/1137) (branch `fix/configure-help-exit-zero`)
- [Resolver: reject PTR answers whose RDLENGTH runs past the response](https://github.com/nginx/nginx/pull/1206) (branch `fix/resolver-ptr-rdlength`)
- [SSL: fix OPENSSL_INIT_SETTINGS and SSL object leaks on error paths](https://github.com/nginx/nginx/pull/1479) (branch `fix/ssl-error-path-leaks`)
- [Darwin, FreeBSD: do not index with the size returned by sysctlbyname() on truncation](https://github.com/nginx/nginx/pull/1512) (branch `fix/sysctlbyname-size-reuse`)
- [Mail: reject CR and LF in POP3 credentials relayed to the backend](https://github.com/nginx/nginx/pull/1620) (branch `fix/mail-pop3-crlf-credentials`)
- [Core: avoid unaligned and aliasing reads in MD5](https://github.com/nginx/nginx/pull/1660) (branch `fix/md5-unaligned-reads`)
- [Core: avoid memcpy() with NULL for empty %V in ngx_sprintf_str()](https://github.com/nginx/nginx/pull/1672) (branch `fix/sprintf-str-null-memcpy`)
- [Core: avoid signed shift overflow in MurmurHash2](https://github.com/nginx/nginx/pull/1721) (branch `fix/murmurhash-signed-shift`)
- [Win32: derive time_t size macros from the C run-time, not pointer size](https://github.com/nginx/nginx/pull/1765) (branch `fix/win32-time-t-macros`)
- [Configure: fix object paths when builddir contains source suffixes](https://github.com/nginx/nginx/pull/1780) (branch `fix/configure-builddir-suffixes`)
- [Configure: detect target byte order at compile time (cross builds)](https://github.com/nginx/nginx/pull/1820) (branch `fix/configure-byte-order-compile-time`)
- [Configure: anchor the nobody/nogroup checks in /etc/group](https://github.com/nginx/nginx/pull/1860) (branch `fix/configure-nobody-group-anchor`)
- [Mail: wait for backend write readiness before replying (Windows errors)](https://github.com/nginx/nginx/pull/1865) (branch `fix/mail-proxy-write-ready`)
- [Resolver: accept responses with the AD bit set](https://github.com/nginx/nginx/pull/1866) (branch `fix/resolver-ad-bit`)
- [Open file cache: honour disable_symlinks for event-validated entries and drop their events](https://github.com/nginx/nginx/pull/1868) (branch `fix/open-file-cache-disable-symlinks-events`)
- [OCSP stapling: re-arm the write event after a partial write](https://github.com/nginx/nginx/pull/1871) (branch `fix/ocsp-write-event`)
- [Mail: clear stale IMAP tag and password after failed authentication](https://github.com/nginx/nginx/pull/1872) (branch `fix/mail-stale-imap-tag-external-passwd`)
- [Core: fix acceptance and rejection of edge-case IPv6 literals](https://github.com/nginx/nginx/pull/1918) (branch `fix/inet6-addr-parsing`)
- [Thread pools: fix use-after-free on worker exit with a full queue](https://github.com/nginx/nginx/pull/1919) (branch `fix/thread-pool-exit-uaf`)
- [Mail: accept AUTH EXTERNAL initial response only if enabled](https://github.com/nginx/nginx/pull/1926) (branch `fix/mail-external-only-if-enabled`)
- [Mail: resume pipelined reading via posted events to bound stack use](https://github.com/nginx/nginx/pull/1928) (branch `fix/mail-posted-read-resume`)
- [Configure: escape double quotes in NGX_CONFIGURE](https://github.com/nginx/nginx/pull/1957) (branch `fix/configure-escape-quotes`)
- [Mail: reset ESMTP flag on HELO and after STARTTLS](https://github.com/nginx/nginx/pull/1960) (branch `fix/mail-smtp-esmtp-reset`)
- [Stream: make $server_name and ssl_preread variables non-cacheable](https://github.com/nginx/nginx/pull/1961) (branch `fix/stream-noncacheable-vars`)
- [SSL: log client-caused handshake errors below crit (tlsfuzzer, BoringSSL)](https://github.com/nginx/nginx/pull/1967) (branch `fix/ssl-error-log-levels`)
- [Core: fix address array size overflow with listen port ranges on 32-bit](https://github.com/nginx/nginx/pull/1973) (branch `fix/inet-add-addr-overflow`)
- [Resolver: check SRV record lengths](https://github.com/nginx/nginx/pull/1982) (branch `fix/resolver-srv-length`)
- [Resolver: fail waiting requests on unusable responses instead of waiting for timeout](https://github.com/nginx/nginx/pull/1983) (branch `fix/resolver-stuck-waiting`)
- [Core: tolerate short reads when copying file data (9p, NFS)](https://github.com/nginx/nginx/pull/2029) (branch `fix/output-chain-short-reads`)
- [Syslog: do not truncate error messages at a null byte](https://github.com/nginx/nginx/pull/2061) (branch `fix/syslog-null-byte`)
- [Configure: pass the selected compiler to bundled libatomic_ops](https://github.com/nginx/nginx/pull/2073) (branch `fix/configure-libatomic-cc`)
- [Configure: fix the NetBSD libexslt include path](https://github.com/nginx/nginx/pull/2074) (branch `fix/configure-netbsd-libexslt-path`)
- [Configure: escape sed metacharacters in manual page paths](https://github.com/nginx/nginx/pull/2076) (branch `fix/configure-manpage-path-escape`)
- [Configure: build the Perl module before installing it (make -j install)](https://github.com/nginx/nginx/pull/2077) (branch `fix/configure-perl-install-order`)
- [Configure: fix libxslt/libexslt library order for static linking](https://github.com/nginx/nginx/pull/2087) (branch `fix/configure-libxslt-lib-order`)
- [Ignore a CGI Status reason phrase not separated by a space, avoiding an invalid status line](https://github.com/nginx/nginx/pull/379) (branch `fix/cgi-status-line-validation`)
- [Fix $upstream_status with proxy_cache and status 000 on HTTP/2 and HTTP/3 for malformed upstream status lines](https://github.com/nginx/nginx/pull/723) (branch `fix/proxy-malformed-status-line`)
- [Count only pending DATA bytes when computing the HTTP/2 request body window, avoiding spurious 500s](https://github.com/nginx/nginx/pull/1006) (branch `fix/h2-body-window-pending-frames`)
- [Bypass the cache instead of returning 500 when a keys_zone node cannot be allocated](https://github.com/nginx/nginx/pull/1197) (branch `fix/cache-node-alloc-bypass`)
- [Reset HTTP/2 proxy ping and settings counters on upstream retry](https://github.com/nginx/nginx/pull/1199) (branch `fix/proxy-v2-reinit-frame-counters`)
- [Check HTTP/2 Content-Type and Location limits after charset and absolute redirect expansion](https://github.com/nginx/nginx/pull/1508) (branch `fix/h2-header-length-after-expansion`)
- [Parse full 32-bit PNG dimensions in image_filter and reject oversized images](https://github.com/nginx/nginx/pull/1575) (branch `fix/image-filter-png-dimensions`)
- [Match Cache-Control, Connection and TE tokens at list element boundaries](https://github.com/nginx/nginx/pull/1577) (branch `fix/header-list-token-matching`)
- [Finalize modern_browser lists defined at the http level](https://github.com/nginx/nginx/pull/1579) (branch `fix/browser-modern-inheritance`)
- [Guard upstream total weight against overflow and the hash points allocation against overrun](https://github.com/nginx/nginx/pull/1582) (branch `fix/upstream-total-weight-overflow`)
- [Do not cache responses whose header block does not fit the 16-bit body_start](https://github.com/nginx/nginx/pull/1585) (branch `fix/cache-body-start-overflow`)
- [Drop hop-by-hop and framing headers from proxied 103 Early Hints responses](https://github.com/nginx/nginx/pull/1604) (branch `fix/early-hints-hop-by-hop`)
- [Count Early Hints bytes in header_size so $body_bytes_sent is correct](https://github.com/nginx/nginx/pull/1606) (branch `fix/early-hints-header-size`)
- [Recheck max_headers against the virtual server selected by Host](https://github.com/nginx/nginx/pull/1623) (branch `fix/max-headers-virtual-server`)
- [Count discarded request body bytes in $request_length](https://github.com/nginx/nginx/pull/1651) (branch `fix/discarded-body-request-length`)
- [Clamp the least_time decay shift to avoid undefined shifts](https://github.com/nginx/nginx/pull/1679) (branch `fix/least-time-shift-ub`)
- [Avoid memcpy with NULL for proxy_pass without a URI](https://github.com/nginx/nginx/pull/1681) (branch `fix/proxy-uri-memcpy-null`)
- [Avoid memcpy with NULL for sticky cookies without a path](https://github.com/nginx/nginx/pull/1682) (branch `fix/sticky-cookie-path-memcpy-null`)
- [Avoid memcpy with NULL when evaluating $request_body](https://github.com/nginx/nginx/pull/1690) (branch `fix/request-body-variable-memcpy-null`)
- [Avoid memcpy with NULL in resolver dup, zone SID copy and cache ETag](https://github.com/nginx/nginx/pull/1691) (branch `fix/memcpy-null-resolver-zone-cache`)
- [Restore the listening address in accept error log messages](https://github.com/nginx/nginx/pull/1710) (branch `fix/accept-error-log-context`)
- [Flush HTTP/2 upstream control frames after empty responses](https://github.com/nginx/nginx/pull/1731) (branch `fix/proxy-v2-flush-control-frames`)
- [Enforce client_max_body_size on discarded chunked request bodies](https://github.com/nginx/nginx/pull/1737) (branch `fix/discarded-chunked-body-max-size`)
- [Avoid NULL pointer arithmetic in ngx_http_script_add_code](https://github.com/nginx/nginx/pull/1749) (branch `fix/script-add-code-null-ub`)
- [Treat not-found variables as false in predicate location tests](https://github.com/nginx/nginx/pull/1755) (branch `fix/predicate-location-not-found`)
- [Avoid calling the copy filter output callback through an incompatible pointer type](https://github.com/nginx/nginx/pull/1762) (branch `fix/copy-filter-function-cast-ub`)
- [Avoid memcpy with NULL in script variable copy](https://github.com/nginx/nginx/pull/1767) (branch `fix/script-copy-var-memcpy-null`)
- [Limit the error_page code overwrite to 999, avoiding status encoder overflow in HTTP/2 and HTTP/3](https://github.com/nginx/nginx/pull/1775) (branch `fix/status-code-overflow-h2-h3`)
- [Omit sticky cookie domains containing characters that inject attributes](https://github.com/nginx/nginx/pull/1776) (branch `fix/sticky-cookie-domain-validation`)
- [Avoid NULL plus offset in ngx_http_map_uri_to_path on empty URIs](https://github.com/nginx/nginx/pull/1782) (branch `fix/map-uri-to-path-null-ub`)
- [Use the right error_log for connections on wildcard listen sockets](https://github.com/nginx/nginx/pull/1796) (branch `fix/wildcard-listen-error-log`)
- [Evaluate HTTP preconditions in RFC 9110 order](https://github.com/nginx/nginx/pull/1809) (branch `fix/precondition-evaluation-order`)
- [Fix X-Accel-Expires and Cache-Control interaction in caching](https://github.com/nginx/nginx/pull/1822) (branch `fix/accel-expires-cache-control`)
- [Reset cache state when switching to the next upstream](https://github.com/nginx/nginx/pull/1826) (branch `fix/next-upstream-cache-state`)
- [Fix hang on upgraded connections](https://github.com/nginx/nginx/pull/1830) (branch `fix/upgraded-connection-hang`)
- [Fix upstream connect error reporting with kqueue and connect time on failure](https://github.com/nginx/nginx/pull/1831) (branch `fix/kqueue-connect-error`)
- [Avoid uninitialized read on an empty SSI include URI](https://github.com/nginx/nginx/pull/1853) (branch `fix/ssi-empty-uri-uninit`)
- [Ignore an invalid If-Unmodified-Since date](https://github.com/nginx/nginx/pull/1854) (branch `fix/invalid-if-unmodified-since`)
- [Fix auto redirect with uwsgi and scgi pass using variables](https://github.com/nginx/nginx/pull/1870) (branch `fix/auto-redirect-variables`)
- [Fix incorrect or duplicate SSI stub output](https://github.com/nginx/nginx/pull/1873) (branch `fix/ssi-stub-duplicate`)
- [Block reading of the request body after errors](https://github.com/nginx/nginx/pull/1874) (branch `fix/request-body-read-block-on-error`)
- [Fix Valgrind complaints about uninitialized values](https://github.com/nginx/nginx/pull/1875) (branch `fix/uninit-string-data-valgrind`)
- [Disable open_file_cache on platforms without pread()](https://github.com/nginx/nginx/pull/1876) (branch `fix/open-file-cache-without-pread`)
- [Fix postpone filter content length check on 32-bit platforms](https://github.com/nginx/nginx/pull/1877) (branch `fix/postpone-content-length-32bit`)
- [Reset gRPC ping and settings counters on upstream retry](https://github.com/nginx/nginx/pull/1878) (branch `fix/grpc-reinit-frame-counters`)
- [Fix double ngx_pfree in the gzip filter](https://github.com/nginx/nginx/pull/1879) (branch `fix/gzip-double-pfree`)
- [Reset nested JSON values on duplicate keys](https://github.com/nginx/nginx/pull/1909) (branch `fix/json-nested-duplicate-keys`)
- [Mark URI changed on rewrite redirects, fixing the alias regression](https://github.com/nginx/nginx/pull/1923) (branch `fix/rewrite-redirect-uri-changed`)
- [Avoid side effects on r->args when creating proxy and grpc requests](https://github.com/nginx/nginx/pull/1930) (branch `fix/args-length-overflow`)
- [Guard cache validity time against overflow](https://github.com/nginx/nginx/pull/1931) (branch `fix/cache-valid-time-overflow`)
- [Reject unexpected 101 Switching Protocols responses](https://github.com/nginx/nginx/pull/1941) (branch `fix/reject-unexpected-upgrade`)
- [Avoid signed overflow parsing slice Content-Range](https://github.com/nginx/nginx/pull/1942) (branch `fix/slice-content-range-overflow`)
- [Fix reading before the buffer with an empty X-Forwarded-For](https://github.com/nginx/nginx/pull/1946) (branch `fix/empty-x-forwarded-for`)
- [Handle HTAB in Vary and do not cache responses with Vary star](https://github.com/nginx/nginx/pull/1948) (branch `fix/vary-htab-star`)
- [Reject URIs that become empty after unescaping](https://github.com/nginx/nginx/pull/1952) (branch `fix/unsafe-uri-empty-after-unescape`)
- [Honour proxy_no_cache when caching errors and fix related leaks](https://github.com/nginx/nginx/pull/1954) (branch `fix/proxy-no-cache-error-paths`)
- [Validate slice response lengths](https://github.com/nginx/nginx/pull/1966) (branch `fix/slice-response-length-validation`)
- [Do not drop flush in the postpone filter](https://github.com/nginx/nginx/pull/1968) (branch `fix/postpone-flush-hang`)
- [Fix image_filter in subrequests](https://github.com/nginx/nginx/pull/1974) (branch `fix/image-filter-subrequests`)
- [Reset state and remove temp copy after a failed cache update](https://github.com/nginx/nginx/pull/1975) (branch `fix/cache-failed-update-cleanup`)
- [Fix HPACK state after skipped header fields on a reset stream](https://github.com/nginx/nginx/pull/1991) (branch `fix/h2-skipped-fields-after-reset`)
- [Copy only the collection for DAV COPY with Depth 0](https://github.com/nginx/nginx/pull/1994) (branch `fix/dav-copy-depth-zero`)
- [Use strong comparison for If-Match](https://github.com/nginx/nginx/pull/2017) (branch `fix/if-match-strong-comparison`)
- [Fix reading past a header value in ngx_http_parse_multi_header_lines](https://github.com/nginx/nginx/pull/2052) (branch `fix/multi-header-lines-overread`)
- [Avoid memcmp with NULL in zone preresolve](https://github.com/nginx/nginx/pull/2067) (branch `fix/zone-preresolve-memcmp-null`)
- [Avoid memcpy with NULL copying zone peer names](https://github.com/nginx/nginx/pull/2092) (branch `fix/zone-peer-name-memcpy-null`)
- [Ignore HTTP/2 upstream frames for previously used streams](https://github.com/nginx/nginx/pull/2093) (branch `fix/h2-upstream-closed-stream-frames`)
- [Account in-flight time correctly on next upstream in least_time](https://github.com/nginx/nginx/pull/2097) (branch `fix/least-time-inflight-next-upstream`)
- [Fix reading an HTTP/2 request body after the client closed the stream (nginx/nginx#2102)](https://github.com/jd82k/nginx/tree/fix/h2-read-body-after-stream-closed) (branch `fix/h2-read-body-after-stream-closed`)
- [Count responses not retried with proxy_next_upstream as failed attempts, so max_fails works again (nginx/nginx#492)](https://github.com/jd82k/nginx/tree/fix/upstream-count-failed-not-retried) (branch `fix/upstream-count-failed-not-retried`)
- [Respect If-Unmodified-Since in DAV PUT, DELETE, COPY and MOVE requests (nginx/nginx#561)](https://github.com/jd82k/nginx/tree/fix/dav-put-if-unmodified-since) (branch `fix/dav-put-if-unmodified-since`)

## Fixes left out: they no longer apply

- [QUIC: resend a PATH_CHALLENGE blocked by congestion and exclude old-path packets at migration](https://github.com/nginx/nginx/pull/1993) (branch `fix/quic-path-challenge-resend`)

## Fixes now upstream

- [QUIC: keep the client connection ID on NAT rebinding instead of dropping the packet](https://github.com/nginx/nginx/pull/1979) (branch `fix/quic-nat-rebinding-shared-cid`)
