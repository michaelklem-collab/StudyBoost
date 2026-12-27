/** Database changes, applied in order and never edited once released. */
export const MIGRATIONS: readonly (readonly string[])[] = [
  [
    `create table users (
      id text primary key, email text not null unique, name text not null, password text not null, birth_year int not null,
      created_at bigint not null, seq bigint not null default 0, premium_until bigint not null default 0,
      stripe_customer text unique, stripe_subscription text, calendar_token text unique
    )`,
    `create table sessions (
      token_hash text primary key, id text not null unique, user_id text not null references users(id) on delete cascade,
      device text not null, created_at bigint not null, last_seen bigint not null, expires_at bigint not null
    )`,
    'create index sessions_user on sessions (user_id)',
    'create table password_resets (token_hash text primary key, user_id text not null references users(id) on delete cascade, expires_at bigint not null)',
    `create table records (
      user_id text not null references users(id) on delete cascade, collection text not null, id text not null,
      data jsonb, updated_at bigint not null, seq bigint not null, primary key (user_id, collection, id)
    )`,
    'create index records_seq on records (user_id, seq)',

    `create table social_profiles (
      user_id text primary key references users(id) on delete cascade, handle text not null unique, name text not null, bio text not null default '',
      findable boolean not null default false, share_workouts boolean not null default false, share_achievements boolean not null default false,
      requests text not null default 'anyone', invite text not null unique, seen_at bigint not null default 0, week jsonb, created_at bigint not null
    )`,
    `create table friendships (
      user_id text not null references social_profiles(user_id) on delete cascade, friend_id text not null references social_profiles(user_id) on delete cascade,
      state text not null check (state in ('asked', 'friend')), partner boolean not null default false, created_at bigint not null, primary key (user_id, friend_id)
    )`,
    'create index friendships_friend on friendships (friend_id)',
    `create table blocks (
      user_id text not null references social_profiles(user_id) on delete cascade, blocked_id text not null references social_profiles(user_id) on delete cascade,
      created_at bigint not null, primary key (user_id, blocked_id)
    )`,
    'create index blocks_blocked on blocks (blocked_id)',
    `create table groups (
      id text primary key, name text not null, about text not null default '', owner_id text not null references social_profiles(user_id) on delete cascade,
      code text not null unique, created_at bigint not null
    )`,
    `create table group_members (
      group_id text not null references groups(id) on delete cascade, user_id text not null references social_profiles(user_id) on delete cascade,
      joined_at bigint not null, primary key (group_id, user_id)
    )`,
    'create index group_members_user on group_members (user_id)',
    `create table posts (
      id text primary key, user_id text not null references social_profiles(user_id) on delete cascade, group_id text references groups(id) on delete cascade,
      text text not null default '', body jsonb not null, created_at bigint not null, hidden boolean not null default false
    )`,
    'create index posts_user on posts (user_id, created_at desc)',
    'create index posts_group on posts (group_id, created_at desc)',
    `create table kudos (
      post_id text not null references posts(id) on delete cascade, user_id text not null references social_profiles(user_id) on delete cascade,
      created_at bigint not null, primary key (post_id, user_id)
    )`,
    `create table comments (
      id text primary key, post_id text not null references posts(id) on delete cascade, user_id text not null references social_profiles(user_id) on delete cascade,
      text text not null, created_at bigint not null, hidden boolean not null default false
    )`,
    'create index comments_post on comments (post_id, created_at)',
    `create table challenges (
      id text primary key, group_id text not null references groups(id) on delete cascade, kind text not null, target int not null,
      start_day text not null, end_day text not null, created_at bigint not null
    )`,
    'create index challenges_group on challenges (group_id, created_at desc)',
    `create table contributions (
      challenge_id text not null references challenges(id) on delete cascade, user_id text not null references social_profiles(user_id) on delete cascade,
      day text not null, value real not null, primary key (challenge_id, user_id, day)
    )`,
    `create table reports (
      id text primary key, reporter_id text not null references users(id) on delete cascade, kind text not null, target_id text not null,
      reason text not null, note text not null default '', created_at bigint not null, unique (reporter_id, kind, target_id)
    )`,

    `create table push_subscriptions (
      endpoint text primary key, user_id text not null references users(id) on delete cascade, p256dh text not null, auth text not null,
      zone text not null, created_at bigint not null
    )`,
    'create index push_user on push_subscriptions (user_id)',
    `create table reminders (
      user_id text not null references users(id) on delete cascade, id text not null, kind text not null, title text not null, body text not null,
      at bigint not null, url text not null, primary key (user_id, id)
    )`,
    'create index reminders_at on reminders (at)',

    'create table ai_usage (user_id text not null references users(id) on delete cascade, day text not null, calls int not null, primary key (user_id, day))',
    'create table food_cache (key text primary key, data jsonb not null, fetched_at bigint not null)',
    'create table stripe_events (id text primary key, at bigint not null)',
    'create table app_secrets (name text primary key, value text not null)',
  ],
  // Whether a subscription stops at the end of the paid period instead of renewing.
  ['alter table users add column premium_ends boolean not null default false'],
  // A one-time code for getting back in. Only its hash is kept.
  ['alter table users add column recovery text'],
];
