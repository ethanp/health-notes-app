-- health role bootstrap
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'health') THEN
    CREATE ROLE health LOGIN;
  END IF;
END
$$;

ALTER ROLE health WITH REPLICATION;
