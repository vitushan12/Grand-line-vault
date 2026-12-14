# v0.2 activation checklist
1. Create a dedicated Supabase project. Keep email verification enabled; set Site URL and allowed redirect URL to https://vitushan12.github.io/Grand-line-vault/.
2. Apply supabase/schema-v02.sql in SQL Editor. New project only. Do not run if already applied.
3. In cloud-config.js use the HTTPS project URL and sb_publishable_ key only. Never commit service_role, sb_secret_, database passwords or access tokens. GitHub Pages is public.
4. Register your owner account, verify email and sign in. Grant admin via SQL Editor using the exact verified email, as documented at the end of the migration. Never allow self-granted admin.
5. Test two non-admin accounts: each can read and edit only their own profile and binder; attempting to read another user ID returns no rows. Confirm a non-admin cannot call admin RPCs or set moderation status. Verify admin can see aggregate metrics and only opted-in individual collection rows, no private purchase price/email.
6. Test signup, email confirmation, password reset, signout, cloud add/edit/remove, copy local binder, contribution approval/rejection, community sync, and phone/browser separation. Check existing guest scanner/binder still work. Configure production SMTP, rate limits, spam controls, privacy notice and account deletion before inviting public users.
7. Market pricing is still sourced from the original local OPTCG feed. Cloud binder refresh does not automatically fetch new quotes. Japanese catalogue coverage, automatic artwork matching, daily pricing ingestion and gameplay remain separate milestones.
