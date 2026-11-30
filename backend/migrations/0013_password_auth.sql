-- Standard email + password authentication, replacing phone + OTP as the
-- primary sign-up/sign-in flow. `email` already existed (unused); `phone`
-- stays for now in case a future module wants it, but is no longer required.
alter table users add column password_hash text;
