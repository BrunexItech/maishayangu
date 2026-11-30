-- 0012_goals_growth.sql enabled+forced RLS on goal_action_steps,
-- goal_progress_updates and goal_reflections but never created a policy for
-- them — with FORCE ROW LEVEL SECURITY and no policy, every operation
-- (including the owner's own inserts) is denied. Discovered via an
-- end-to-end smoke test of the new endpoints. Same pattern as the existing
-- goal_milestones_isolation/goal_links_isolation policies.
create policy goal_action_steps_isolation on goal_action_steps
  using (goal_id in (select id from goals where user_id = current_setting('app.current_user_id', true)::uuid));
create policy goal_progress_updates_isolation on goal_progress_updates
  using (goal_id in (select id from goals where user_id = current_setting('app.current_user_id', true)::uuid));
create policy goal_reflections_isolation on goal_reflections
  using (user_id = current_setting('app.current_user_id', true)::uuid);
