BEGIN;
CREATE TABLE users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL UNIQUE CHECK (email = lower(btrim(email))),
  password_hash text,
  email_verified_at timestamptz,
  role text NOT NULL DEFAULT 'customer' CHECK (role IN ('customer','admin')),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE oauth_accounts (
  provider text NOT NULL,
  provider_subject text NOT NULL,
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  PRIMARY KEY (provider, provider_subject)
);
CREATE TABLE packages (
  id text PRIMARY KEY,
  title text NOT NULL,
  price_toman integer NOT NULL CHECK (price_toman > 0)
);
INSERT INTO packages VALUES
 ('letting-go','۷ روز رها کردن',690000),
 ('sleep','۵ شب خواب آرام',590000),
 ('self-love','خودت رو دوست داشته باش',690000);
CREATE TABLE orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id),
  package_id text NOT NULL REFERENCES packages(id),
  amount_toman integer NOT NULL CHECK (amount_toman > 0),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected')),
  created_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz,
  reviewed_by uuid REFERENCES users(id),
  bank_reference text UNIQUE
);
CREATE TABLE entitlements (
  user_id uuid NOT NULL REFERENCES users(id),
  package_id text NOT NULL REFERENCES packages(id),
  granted_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, package_id)
);
COMMIT;
