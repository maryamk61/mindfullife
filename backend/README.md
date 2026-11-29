# MindfulLife authentication foundation

Proposed deployment: Node.js backend and PostgreSQL on an Iranian hosting region (Liara is a candidate). Keep the existing HTML/CSS and package cards unchanged. Serve frontend and API from the same HTTPS origin in production.

## Authentication
- Email/password registration, verification, login, password reset and logout.
- Google OAuth via a maintained authentication library, with state/nonce and verified identity checks. Never silently link unverified accounts.
- Hash passwords with Argon2id; use rate limits and secure HttpOnly SameSite cookies with server-side sessions and CSRF protection.
- Store secrets only in server environment variables, never in public GitHub files.
- Test email delivery, Google OAuth and site access from Iranian networks before launch.

## Orders
- Prices in integer toman; server controls prices.
- Require login before creating an order. Create a unique order reference.
- Display card transfer instructions and WhatsApp contact; customer attaches receipt manually.
- Administrator verifies actual bank deposit, then approves the order and grants access in a single database transaction.
- Private audio storage, server-side entitlement checks, short-lived signed URLs. No paid files in public repository.
- Administrator authorization enforced server-side; audit approvals.

## Initial database
See schema.sql. This is a draft schema, not an operational authentication implementation. Apply through a migration after reviewing and testing. No live infrastructure or Google/email credentials have been configured yet.
