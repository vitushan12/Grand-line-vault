-- Grand Line Vault v0.2. Run once in a NEW Supabase project.
-- Do not run on an unrelated database. All tables have RLS.
begin;
create table public.glv_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 60),
  share_collection boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.glv_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
create table public.glv_binder (
  user_id uuid not null references auth.users(id) on delete cascade,
  id text not null check (char_length(id) between 1 and 200),
  printing_id text not null check (char_length(printing_id) between 1 and 1000),
  card jsonb not null check (jsonb_typeof(card)='object' and octet_length(card::text)<20000),
  qty integer not null check (qty between 1 and 9999),
  binder text not null check (char_length(binder) between 1 and 100),
  condition text not null check (condition in ('Near mint','Lightly played','Moderately played','Heavily played','Damaged','Graded / other')),
  paid numeric(12,2) check (paid >= 0),
  updated_at timestamptz not null default now(),
  primary key(user_id,id)
);
create table public.glv_contributions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  card jsonb not null check (jsonb_typeof(card)='object' and octet_length(card::text)<12000
    and coalesce(card->>'code','') ~ '^(OP|ST|EB|PRB)[0-9]{2}-[0-9]{3}$|^P-[0-9]{3}$|^DON!!$'
    and char_length(coalesce(card->>'name','')) between 1 and 160),
  note text not null default '' check(char_length(note)<=1000),
  status text not null default 'pending' check(status in ('pending','approved','rejected')),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);
create table public.glv_community_cards (
  id uuid primary key,
  card jsonb not null,
  approved_at timestamptz not null default now()
);
create index glv_binder_user on public.glv_binder(user_id);
create index glv_contrib_user on public.glv_contributions(user_id);
create index glv_contrib_status on public.glv_contributions(status,created_at);
alter table public.glv_profiles enable row level security;
alter table public.glv_admins enable row level security;
alter table public.glv_binder enable row level security;
alter table public.glv_contributions enable row level security;
alter table public.glv_community_cards enable row level security;
revoke all on public.glv_profiles,public.glv_admins,public.glv_binder,public.glv_contributions,public.glv_community_cards from public, anon, authenticated;
grant select,insert on public.glv_profiles to authenticated;
grant update(display_name,share_collection) on public.glv_profiles to authenticated;
grant select,insert,update,delete on public.glv_binder to authenticated;
grant select on public.glv_contributions to authenticated;
grant insert(user_id,card,note) on public.glv_contributions to authenticated;
grant select on public.glv_community_cards to authenticated;
create function public.glv_is_admin() returns boolean language sql stable security definer set search_path='' as $$
  select exists(select 1 from public.glv_admins where user_id=(select auth.uid()));
$$;
revoke all on function public.glv_is_admin() from public,anon,authenticated;
grant execute on function public.glv_is_admin() to authenticated;
create policy own_profile_select on public.glv_profiles for select to authenticated using(id=(select auth.uid()));
create policy own_profile_insert on public.glv_profiles for insert to authenticated with check(id=(select auth.uid()));
create policy own_profile_update on public.glv_profiles for update to authenticated using(id=(select auth.uid())) with check(id=(select auth.uid()));
create policy own_binder on public.glv_binder for all to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));
create policy contribution_read on public.glv_contributions for select to authenticated using(user_id=(select auth.uid()) or (select public.glv_is_admin()));
create policy contribution_submit on public.glv_contributions for insert to authenticated with check(user_id=(select auth.uid()) and status='pending');
create policy community_read on public.glv_community_cards for select to authenticated using(true);
-- Only administrators can moderate. Never accept a user-supplied market price or image URL into the shared catalogue.
create function public.glv_review(p_id uuid,p_approve boolean) returns void language plpgsql security definer set search_path='' as $$
declare c jsonb;
begin
  if not public.glv_is_admin() then raise exception 'Admin access required'; end if;
  select card into c from public.glv_contributions where id=p_id and status='pending' for update;
  if not found then raise exception 'Submission is no longer pending'; end if;
  if p_approve then
    insert into public.glv_community_cards(id,card) values(p_id,
      jsonb_build_object('id','community:'||p_id::text,'code',left(c->>'code',24),'name',left(c->>'name',160),
      'variant',left(coalesce(c->>'variant','Unspecified printing'),100),'language',left(coalesce(c->>'language','EN'),20),
      'set',left(coalesce(c->>'set',''),100),'color',left(coalesce(c->>'color',''),100),'type',left(coalesce(c->>'type',''),100),
      'rarity',left(coalesce(c->>'rarity',''),30),'traits',left(coalesce(c->>'traits',''),400),
      'effect',left(coalesce(c->>'effect',''),2000),'price',null,'image','','source','Community reviewed'));
  end if;
  update public.glv_contributions set status=case when p_approve then 'approved' else 'rejected' end,reviewed_at=now() where id=p_id;
end; $$;
create function public.glv_admin_summary() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
  if not public.glv_is_admin() then raise exception 'Admin access required'; end if;
  return jsonb_build_object('profiles',(select count(*) from public.glv_profiles),
    'cloud_entries',(select count(*) from public.glv_binder),'cards',(select coalesce(sum(qty),0) from public.glv_binder),
    'pending',(select count(*) from public.glv_contributions where status='pending'),
    'approved',(select count(*) from public.glv_community_cards),
    'sharing_profiles',(select count(*) from public.glv_profiles where share_collection));
end; $$;
-- Shared data deliberately excludes emails, purchase prices, binder labels and private rows.
create function public.glv_admin_shared() returns table(display_name text,card_code text,card_name text,printing text,quantity integer)
language plpgsql stable security definer set search_path='' as $$
begin
  if not public.glv_is_admin() then raise exception 'Admin access required'; end if;
  return query select p.display_name,b.card->>'code',b.card->>'name',b.card->>'variant',b.qty
    from public.glv_binder b join public.glv_profiles p on p.id=b.user_id
    where p.share_collection order by b.updated_at desc limit 200;
end; $$;
revoke all on function public.glv_review(uuid,boolean),public.glv_admin_summary(),public.glv_admin_shared() from public,anon,authenticated;
grant execute on function public.glv_review(uuid,boolean),public.glv_admin_summary(),public.glv_admin_shared() to authenticated;
commit;
-- After your owner account has registered, grant admin in SQL Editor ONLY:
-- insert into public.glv_admins(user_id) select id from auth.users where email='YOUR_VERIFIED_OWNER_EMAIL' on conflict do nothing;
