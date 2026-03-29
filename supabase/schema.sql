-- Supabase schema for undangan comment system
-- Run this in Supabase SQL Editor.

create extension if not exists pgcrypto;

create table if not exists public.comments (
    uuid uuid primary key default gen_random_uuid(),
    own uuid not null default gen_random_uuid(),
    parent_uuid uuid null references public.comments(uuid) on delete cascade,
    name text not null check (char_length(trim(name)) between 2 and 50),
    presence boolean not null default true,
    comment text null check (comment is null or char_length(comment) between 1 and 1000),
    gif_url text null,
    is_admin boolean not null default false,
    ip text null,
    user_agent text null,
    like_count integer not null default 0 check (like_count >= 0),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint comments_body_check check (comment is not null or gif_url is not null)
);

create table if not exists public.comment_likes (
    uuid uuid primary key default gen_random_uuid(),
    comment_uuid uuid not null references public.comments(uuid) on delete cascade,
    session_id text not null,
    created_at timestamptz not null default now(),
    constraint comment_likes_session_check check (char_length(trim(session_id)) >= 8),
    constraint comment_likes_unique unique (comment_uuid, session_id)
);

create index if not exists comments_created_at_idx
    on public.comments (created_at desc);

create index if not exists comments_parent_uuid_idx
    on public.comments (parent_uuid, created_at asc);

create index if not exists comment_likes_comment_uuid_idx
    on public.comment_likes (comment_uuid);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
    new.updated_at = now();
    return new;
end;
$$;

create or replace trigger comments_set_updated_at
before update on public.comments
for each row
execute function public.set_updated_at();

create or replace view public.comments_threaded as
select
    c.uuid,
    c.own,
    c.parent_uuid,
    c.name,
    c.presence,
    c.comment,
    c.gif_url,
    c.is_admin,
    c.ip,
    c.user_agent,
    c.like_count,
    (c.parent_uuid is null) as is_parent,
    c.created_at,
    c.updated_at
from public.comments c
order by c.created_at desc;

alter table public.comments enable row level security;
alter table public.comment_likes enable row level security;

-- Public read access for invitation visitors.
drop policy if exists comments_select_public on public.comments;
create policy comments_select_public
on public.comments
for select
using (true);

-- Public insert access for invitation visitors.
drop policy if exists comments_insert_public on public.comments;
create policy comments_insert_public
on public.comments
for insert
with check (
    is_admin = false
    and (parent_uuid is null or parent_uuid is not null)
);

-- Optional: allow public update/delete only if client knows the row's own token.
-- This mirrors the original template idea where each comment has a private "own" token.
drop policy if exists comments_update_by_own on public.comments;
create policy comments_update_by_own
on public.comments
for update
using (own::text = current_setting('request.headers', true)::json ->> 'x-comment-own')
with check (own::text = current_setting('request.headers', true)::json ->> 'x-comment-own');

drop policy if exists comments_delete_by_own on public.comments;
create policy comments_delete_by_own
on public.comments
for delete
using (own::text = current_setting('request.headers', true)::json ->> 'x-comment-own');

-- Public read/insert/delete for likes. Use a client-generated session_id.
drop policy if exists comment_likes_select_public on public.comment_likes;
create policy comment_likes_select_public
on public.comment_likes
for select
using (true);

drop policy if exists comment_likes_insert_public on public.comment_likes;
create policy comment_likes_insert_public
on public.comment_likes
for insert
with check (true);

drop policy if exists comment_likes_delete_by_session on public.comment_likes;
create policy comment_likes_delete_by_session
on public.comment_likes
for delete
using (session_id = current_setting('request.headers', true)::json ->> 'x-session-id');

create or replace function public.sync_comment_like_count()
returns trigger
language plpgsql
as $$
begin
    if tg_op = 'INSERT' then
        update public.comments
        set like_count = like_count + 1
        where uuid = new.comment_uuid;
        return new;
    end if;

    if tg_op = 'DELETE' then
        update public.comments
        set like_count = greatest(like_count - 1, 0)
        where uuid = old.comment_uuid;
        return old;
    end if;

    return null;
end;
$$;

drop trigger if exists comment_likes_sync_insert on public.comment_likes;
create trigger comment_likes_sync_insert
after insert on public.comment_likes
for each row
execute function public.sync_comment_like_count();

drop trigger if exists comment_likes_sync_delete on public.comment_likes;
create trigger comment_likes_sync_delete
after delete on public.comment_likes
for each row
execute function public.sync_comment_like_count();
