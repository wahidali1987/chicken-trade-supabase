alter table farmers add column if not exists archived boolean not null default false;
alter table customers add column if not exists archived boolean not null default false;
