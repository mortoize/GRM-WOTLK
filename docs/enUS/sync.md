# Synchronization

PROTOCOL 2 SYNCHRONIZATION

The prefix is GRM335V2. Protocol-1 packets and mixed whole-record snapshots are not accepted. Every client that previously held protected data must be upgraded; the new client cannot stop an old client from running its own old code.

The GUILD channel is used for discovery and public change notices only. Actual state transfers are targeted addon WHISPER documents. Protected notices, manifests and data are only targeted to recipients allowed to read that scope.

There are two disclosure levels, implemented as separate field-specific views so read and write grants remain independent: roster, tags, Guild Notes, Raid Notes, profiles, Private Notes, Warnings and request inbox. Separate digests prevent a warning edit from changing the public digest.

A manifest identifies changed records. Only missing/different records are requested. Explicit tombstones preserve deletions against older peers. This is record-level delta catch-up, not a repeated full database broadcast. Each warning has its own record, so a long warning history is transferred in bounded pages.

A viewer chooses a reachable authorized publisher for each scope, preferring an authorized GM and then a stable name order. Publisher peers reconcile with each other. This reduces duplicate snapshot responses; it is not a distributed leadership lease or partition-proof consensus.

Packets are throttled, bounded and checksummed. Missing ACKs trigger at most two retries, counted from the final transmitted fragment. Completed-session deduplication makes a retry safe. Checksums detect accidental corruption; they are not encryption or a cryptographic signature.

Synchronization runs while the window is closed. Periodic discovery checks run every 45 seconds; online peers receive coalesced changes. Offline characters catch up when they return. /grm sync and /grm fullsync remain available for manual reconciliation. To share a link from a hidden Officer Note, an authorized client can enable automatic Officer Note link publishing or record the link manually.

After a demotion, pending transfers are checked again and inaccessible cached data is purged by compliant clients. Data previously copied outside the addon cannot be recalled.
