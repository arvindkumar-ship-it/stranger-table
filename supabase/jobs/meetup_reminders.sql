-- Optional deployment step. Enable pg_cron in this project's Extensions first.
-- Scheduling under the same job name and database role updates the existing job.
select cron.schedule('stranger-table-reminders','*/5 * * * *','select public.run_scheduled_jobs()');
