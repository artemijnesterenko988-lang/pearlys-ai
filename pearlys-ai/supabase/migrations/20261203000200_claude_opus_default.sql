alter table public.profiles alter column preferences set default '{"model":"claude-opus-5-5","temperature":0.7,"code_mode":false,"auto_memory":false}'::jsonb;

update public.profiles
set preferences = jsonb_set(coalesce(preferences, '{}'::jsonb), '{model}', '"claude-opus-5-5"'::jsonb, true)
where coalesce(preferences->>'model', '') in ('', 'gpt-4o-mini');
