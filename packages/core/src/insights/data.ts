import type { Badge, Checkin, Metric, Profile, Settings, Sleep, Stored } from '../model/records.ts';
import type { FindExercise } from '../training/sets.ts';

/** The slice of someone's records that the insight functions read. */
export interface Data {
  profile: Profile;
  settings: Settings;
  workouts: readonly Stored<'workouts'>[];
  activities: readonly Stored<'activities'>[];
  foodLogs: readonly Stored<'foodLogs'>[];
  water: readonly Stored<'water'>[];
  sleep: readonly (Sleep & { id: string })[];
  checkins: readonly (Checkin & { id: string })[];
  habits: readonly Stored<'habits'>[];
  habitLogs: readonly Stored<'habitLogs'>[];
  goals: readonly Stored<'goals'>[];
  metrics: readonly (Metric & { id: string })[];
  wellness: readonly Stored<'wellness'>[];
  programs: readonly Stored<'programs'>[];
  badges: readonly (Badge & { id: string })[];
  find: FindExercise;
}
