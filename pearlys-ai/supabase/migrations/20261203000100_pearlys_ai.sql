create extension if not exists vector with schema extensions;

create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 display_name text, system_prompt text,
 preferences jsonb not null default '{"model":"claude-opus-5-5","temperature":0.7,"code_mode":false}'::jsonb,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.chats (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 title text not null default 'Новый чат' check (char_length(title) between 1 and 200),
 archived boolean not null default false, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.messages (
 id uuid primary key default gen_random_uuid(), chat_id uuid not null references public.chats(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 role text not null check (role in ('user','assistant','system')), content text not null,
 metadata jsonb not null default '{}'::jsonb, created_at timestamptz not null default now()
);
create table if not exists public.memories (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 content text not null check (char_length(content) between 1 and 4000), source text not null default 'user',
 importance smallint not null default 3 check (importance between 1 and 5),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.documents (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 document_id uuid not null, title text not null, chunk_index integer not null default 0,
 content text not null, embedding extensions.vector(1536), metadata jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now(), unique(document_id, chunk_index)
);
create index if not exists chats_user_updated_idx on public.chats(user_id, updated_at desc);
create index if not exists messages_chat_created_idx on public.messages(chat_id, created_at);
create index if not exists memories_user_updated_idx on public.memories(user_id, updated_at desc);
create index if not exists documents_user_doc_idx on public.documents(user_id, document_id);
create index if not exists documents_embedding_hnsw_idx on public.documents using hnsw (embedding extensions.vector_cosine_ops) where embedding is not null;
alter table public.profiles enable row level security;
alter table public.chats enable row level security;
alter table public.messages enable row level security;
alter table public.memories enable row level security;
alter table public.documents enable row level security;
drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles for select to authenticated using ((select auth.uid()) = id);
drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles for insert to authenticated with check ((select auth.uid()) = id);
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
drop policy if exists chats_select_own on public.chats;
create policy chats_select_own on public.chats for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists chats_insert_own on public.chats;
create policy chats_insert_own on public.chats for insert to authenticated with check ((select auth.uid()) = user_id);
drop policy if exists chats_update_own on public.chats;
create policy chats_update_own on public.chats for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
drop policy if exists chats_delete_own on public.chats;
create policy chats_delete_own on public.chats for delete to authenticated using ((select auth.uid()) = user_id);
drop policy if exists messages_select_own on public.messages;
create policy messages_select_own on public.messages for select to authenticated using ((select auth.uid()) = user_id and exists (select 1 from public.chats c where c.id = chat_id and c.user_id = (select auth.uid())));
drop policy if exists messages_insert_own on public.messages;
create policy messages_insert_own on public.messages for insert to authenticated with check ((select auth.uid()) = user_id and exists (select 1 from public.chats c where c.id = chat_id and c.user_id = (select auth.uid())));
drop policy if exists messages_delete_own on public.messages;
create policy messages_delete_own on public.messages for delete to authenticated using ((select auth.uid()) = user_id);
drop policy if exists memories_select_own on public.memories;
create policy memories_select_own on public.memories for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists memories_insert_own on public.memories;
create policy memories_insert_own on public.memories for insert to authenticated with check ((select auth.uid()) = user_id);
drop policy if exists memories_update_own on public.memories;
create policy memories_update_own on public.memories for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
drop policy if exists memories_delete_own on public.memories;
create policy memories_delete_own on public.memories for delete to authenticated using ((select auth.uid()) = user_id);
drop policy if exists documents_select_own on public.documents;
create policy documents_select_own on public.documents for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists documents_insert_own on public.documents;
create policy documents_insert_own on public.documents for insert to authenticated with check ((select auth.uid()) = user_id);
drop policy if exists documents_update_own on public.documents;
create policy documents_update_own on public.documents for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
drop policy if exists documents_delete_own on public.documents;
create policy documents_delete_own on public.documents for delete to authenticated using ((select auth.uid()) = user_id);
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.chats to authenticated;
grant select, insert, delete on public.messages to authenticated;
grant select, insert, update, delete on public.memories to authenticated;
grant select, insert, update, delete on public.documents to authenticated;
create or replace function public.match_documents(query_embedding extensions.vector(1536), match_count integer default 5)
returns table (id uuid, document_id uuid, title text, content text, similarity double precision)
language sql stable set search_path = ''
as $$
 select d.id,d.document_id,d.title,d.content,
        1 - (d.embedding OPERATOR(extensions.<=>) query_embedding) as similarity
 from public.documents d
 where d.user_id=(select auth.uid()) and d.embedding is not null
 order by d.embedding OPERATOR(extensions.<=>) query_embedding
 limit greatest(1,least(match_count,10));
$$;
revoke all on function public.match_documents(extensions.vector, integer) from public;
grant execute on function public.match_documents(extensions.vector, integer) to authenticated;
