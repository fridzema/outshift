# Local development security boundary

Loopback only. No public deployment. Use disposable driver credentials. Passwords use salted scrypt. Session secrets use 32 random bytes, hashed at rest, expire after eight hours and are revoked by logout. Browser cookies are HttpOnly and SameSite Strict with Secure in production mode. All writes require JSON and a custom header with no cross-origin permission. Native bearer credentials stay in memory and use HTTPS outside the exact default loopback URL. Browser and native credentials are not interchangeable. The native token currently carries full player command rights.

The API limits requests per IP, validates command fields, scopes inventory access by authenticated owner and stores immutable request bodies for successful actions keyed by player and UUID. Retrying an identical command returns current state. Changed payloads conflict. Failures roll back the receipt too. Public projections inside authenticated sessions show driver name, XP and model names. Listings include asset history. No private balances in discovery.

Before internet exposure require TLS, origin and host allowlists, separate migration and restricted runtime roles, credential recovery and abuse controls, least-privilege tokens, session pruning, pagination, security review, monitoring and restore drills. Never log bodies, bearer strings or cookies. Do not enable chat before reporting, blocking and moderation exist.

## Mission V

Pending commands are scoped by actor and stored without credentials. X-Actor detects a changed browser session. Native stores listing and command IDs. Receipt status requires authentication. The dropped-reply header works only under NODE_ENV=test. Ship no development cluster. Starter laundering remains possible. Require grant provenance, native scope restrictions and crew name moderation before opening registration.

## Mission VI
Starter laundering is narrowed by bound provenance (see ECONOMY.md) and an hourly per-IP registration limit. Never set GRANT_POLICY=open outside disposable test runs.
Browser command recovery holds an account-scoped Web Lock from the pending-record check until the response or receipt resolves, so a second tab cannot send or overwrite an unresolved command (browser.mjs exercises this with two real tabs). A storage write failure aborts before sending. 400, 409 and 429 clear the record because the server rolled back or never ran the command; an unknown receipt never does. Browsers without Web Locks fall back to the earlier single-record check.
Mission VI social controls (migration 11): blocking in either direction hides profiles and discovery and refuses purchases, contract acceptance, crew invites and friend requests between the pair; blocking removes friendship and pending invites. Non-discoverable profiles are visible to friends only. Profile lines reject markup and control characters. Reports are stored once per reporter, subject and reason, ten per day. There is no moderator tooling or chat yet; reports are only recorded.
