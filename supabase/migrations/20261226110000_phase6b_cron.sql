create extension if not exists pg_cron with schema pg_catalog;

-- Remove an older copy of the job, then create it again.
select cron.unschedule(jobid) from cron.job where jobname = 'resq-expire-offers';

select cron.schedule(
  'resq-expire-offers',
  '15 seconds',
  $$select public.expire_offers();$$
);
