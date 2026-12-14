-- Only dedicated authenticated avatar uploads write this relative image path.
ALTER TABLE users ADD COLUMN avatar_url VARCHAR(255) NULL AFTER district;
