# Task: Fix Errors in request.js (Secure Context Cache Issue)

## Steps:
- [x] Step 1: Update request.js - Guard pool.init() for !isSecureContext, skip cache init but call callback.
- [x] Step 2: Update request.js - In cacheWrapper, check isSecureContext before getInstance, fallback dummy no-op cache object.
- [x] Step 3: Update cache.js - Guard cacheWrapper calls with isSecureContext fallback to direct fetch/blob.
- [x] Step 4: Lint passed.
- [x] Step 5: Tested successfully - no secure context errors.
- [x] Step 6: Ready to build/run `npm run dev` for local HTTPS-free testing.
- [x] Complete

