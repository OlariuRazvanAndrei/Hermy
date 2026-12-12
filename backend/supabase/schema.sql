-- Hermes database schema. Run once in Supabase: Dashboard -> SQL Editor -> paste -> Run.
-- Matches the data model in AGENTS.md. Do not change it without the team's agreement.
--
-- user_id is text (not uuid) so the demo user "demo-user" works before login exists.
-- The backend connects with the service_role key and filters by user_id itself,
-- so Row Level Security stays enabled with no policies (the app never talks to these tables directly).

create table if not exists goals (
    id          bigint generated always as identity primary key,
    user_id     text    not null,
    title       text    not null,
    type        text    not null default 'activity' check (type in ('activity', 'screen_limit')),
    minutes     integer not null default 0 check (minutes >= 0),
    app         text,
    target      integer not null default 1 check (target >= 0),
    unit        text    not null default 'zile',
    start_date  date    not null,
    end_date    date,
    created_at  timestamptz not null default now(),
    -- A screen_limit goal must say which app it limits.
    check (type <> 'screen_limit' or app is not null)
);
create index if not exists goals_user_id_idx on goals (user_id);

create table if not exists checkins (
    id        bigint generated always as identity primary key,
    goal_id   bigint  not null references goals (id) on delete cascade,
    date      date    not null,
    done      boolean not null,
    note      text,
    ai_reply  text,
    -- One check-in per goal per day; a second POST replaces the first (upsert).
    unique (goal_id, date)
);

create table if not exists screen_time (
    user_id    text    not null,
    date       date    not null,
    app        text    not null,
    app_label  text,
    minutes    integer not null check (minutes >= 0),
    -- The phone re-sends the last 7 days; the newest value replaces the old one (upsert).
    primary key (user_id, date, app)
);

alter table goals       enable row level security;
alter table checkins    enable row level security;
alter table screen_time enable row level security;

-- The chat with the mascot (R4). The AI reads the last messages back as its memory.
create table if not exists chat_messages (
    id            bigint generated always as identity primary key,
    user_id       text        not null,
    from_user     boolean     not null,
    text          text        not null,
    mascot_state  text check (mascot_state in ('happy', 'sad', 'neutral', 'excited', 'sleepy')),
    sent_at       timestamptz not null default now()
);
create index if not exists chat_messages_user_id_idx on chat_messages (user_id, id);
alter table chat_messages enable row level security;
