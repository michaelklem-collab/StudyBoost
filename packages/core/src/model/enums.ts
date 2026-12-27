export const GOALS = [
  'muscle', 'strength', 'endurance', 'mobility', 'active', 'performance', 'eating', 'recovery',
] as const;
export type Goal = (typeof GOALS)[number];

export const GOAL_INFO: Record<Goal, { label: string; blurb: string }> = {
  muscle: { label: 'Build muscle', blurb: 'Steady volume, close to your limit, with enough food and sleep to grow.' },
  strength: { label: 'Get stronger', blurb: 'Heavier sets on the big lifts, longer rests, patient progress.' },
  endurance: { label: 'Build endurance', blurb: 'Mostly easy minutes, a little hard work, legs that hold up.' },
  mobility: { label: 'Move better', blurb: 'More range, more control, less stiffness.' },
  active: { label: 'Be more active', blurb: 'Short, repeatable sessions that fit a normal week.' },
  performance: { label: 'Perform in sport', blurb: 'Power, strength and conditioning in balance.' },
  eating: { label: 'Eat well', blurb: 'Regular meals, enough protein and fibre, no forbidden foods.' },
  recovery: { label: 'Sleep and recover', blurb: 'A steady bedtime, lighter days when you need them.' },
};

export const EXPERIENCE = ['beginner', 'intermediate', 'advanced'] as const;
export type Experience = (typeof EXPERIENCE)[number];

export const EQUIPMENT = [
  'barbell', 'rack', 'bench', 'dumbbell', 'kettlebell', 'cable', 'machine', 'smith', 'pullup-bar', 'dip-bars',
  'band', 'ez-bar', 'trap-bar', 'landmine', 'box', 'rings', 'ab-wheel', 'medicine-ball', 'stability-ball',
  'foam-roller', 'jump-rope', 'battle-rope', 'sled', 'rower', 'bike', 'treadmill', 'elliptical', 'stair-climber',
] as const;
export type Equipment = (typeof EQUIPMENT)[number];

export const EQUIPMENT_LABEL: Record<Equipment, string> = {
  barbell: 'Barbell', rack: 'Squat rack', bench: 'Bench', dumbbell: 'Dumbbells', kettlebell: 'Kettlebell',
  cable: 'Cable machine', machine: 'Weight machines', smith: 'Smith machine', 'pullup-bar': 'Pull-up bar',
  'dip-bars': 'Dip bars', band: 'Resistance bands', 'ez-bar': 'EZ bar', 'trap-bar': 'Trap bar', landmine: 'Landmine',
  box: 'Box or step', rings: 'Rings or suspension straps', 'ab-wheel': 'Ab wheel', 'medicine-ball': 'Medicine ball',
  'stability-ball': 'Stability ball', 'foam-roller': 'Foam roller', 'jump-rope': 'Jump rope',
  'battle-rope': 'Battle ropes', sled: 'Sled', rower: 'Rowing machine', bike: 'Bike', treadmill: 'Treadmill',
  elliptical: 'Elliptical', 'stair-climber': 'Stair climber',
};

/** One-tap starting points for the equipment picker. */
export const EQUIPMENT_PRESETS: { id: string; label: string; blurb: string; items: Equipment[] }[] = [
  { id: 'none', label: 'No equipment', blurb: 'Floor space and body weight', items: [] },
  { id: 'home', label: 'Home basics', blurb: 'Dumbbells, bands, a bench', items: ['dumbbell', 'band', 'bench', 'box', 'foam-roller'] },
  { id: 'garage', label: 'Home gym', blurb: 'Barbell, rack, bench, pull-up bar', items: ['barbell', 'rack', 'bench', 'dumbbell', 'kettlebell', 'pullup-bar', 'band', 'box', 'foam-roller', 'jump-rope'] },
  { id: 'gym', label: 'Full gym', blurb: 'Everything a commercial gym has', items: [...EQUIPMENT] },
];

export const MUSCLES = [
  'chest', 'front-delts', 'side-delts', 'rear-delts', 'lats', 'upper-back', 'traps', 'lower-back', 'biceps',
  'triceps', 'forearms', 'abs', 'obliques', 'glutes', 'quads', 'hamstrings', 'adductors', 'abductors', 'calves',
  'hip-flexors', 'neck',
] as const;
export type Muscle = (typeof MUSCLES)[number];

export const MUSCLE_LABEL: Record<Muscle, string> = {
  chest: 'Chest', 'front-delts': 'Front delts', 'side-delts': 'Side delts', 'rear-delts': 'Rear delts', lats: 'Lats',
  'upper-back': 'Upper back', traps: 'Traps', 'lower-back': 'Lower back', biceps: 'Biceps', triceps: 'Triceps',
  forearms: 'Forearms', abs: 'Abs', obliques: 'Obliques', glutes: 'Glutes', quads: 'Quads', hamstrings: 'Hamstrings',
  adductors: 'Inner thigh', abductors: 'Outer hip', calves: 'Calves', 'hip-flexors': 'Hip flexors', neck: 'Neck',
};

/** The coarser groups used for filters, weekly volume and recovery. */
export const MUSCLE_GROUPS = {
  chest: { label: 'Chest', muscles: ['chest'] },
  back: { label: 'Back', muscles: ['lats', 'upper-back', 'traps', 'lower-back'] },
  shoulders: { label: 'Shoulders', muscles: ['front-delts', 'side-delts', 'rear-delts'] },
  arms: { label: 'Arms', muscles: ['biceps', 'triceps', 'forearms'] },
  legs: { label: 'Legs', muscles: ['quads', 'hamstrings', 'adductors', 'calves', 'hip-flexors'] },
  glutes: { label: 'Glutes', muscles: ['glutes', 'abductors'] },
  core: { label: 'Core', muscles: ['abs', 'obliques'] },
} as const satisfies Record<string, { label: string; muscles: readonly Muscle[] }>;
export type MuscleGroup = keyof typeof MUSCLE_GROUPS;
export const MUSCLE_GROUP_IDS = Object.keys(MUSCLE_GROUPS) as MuscleGroup[];

export const groupOf = (m: Muscle): MuscleGroup =>
  MUSCLE_GROUP_IDS.find((g) => (MUSCLE_GROUPS[g].muscles as readonly Muscle[]).includes(m)) ?? 'back';

/** What someone likes doing, which tips the choice of exercises. */
export const LIKES = ['weights', 'bodyweight', 'machines', 'cardio', 'stretching'] as const;
export type Like = (typeof LIKES)[number];
export const LIKE_LABEL: Record<Like, string> = { weights: 'Free weights', bodyweight: 'Body-weight moves', machines: 'Machines and cables', cardio: 'Getting out of breath', stretching: 'Stretching' };
/** What tends to get in the way, and what the plan does about it. */
export const HURDLES = ['time', 'energy', 'forget', 'bored', 'unsure'] as const;
export type Hurdle = (typeof HURDLES)[number];
export const HURDLE_INFO: Record<Hurdle, { label: string; plan: string }> = {
  time: { label: 'Not enough time', plan: 'Smaller exercises are paired up, so you rest less and finish sooner.' },
  energy: { label: 'Low energy', plan: 'The first two weeks are lighter and sets stop further from your limit.' },
  forget: { label: 'I forget', plan: 'You get a reminder on training days, at the time you picked.' },
  bored: { label: 'I get bored', plan: 'Exercises repeat as little as possible through the week.' },
  unsure: { label: 'Not sure what to do', plan: 'Every move is shown one at a time, with a voice telling you what comes next.' },
};
export const DAY_TIMES = ['morning', 'midday', 'evening'] as const;
export type DayTime = (typeof DAY_TIMES)[number];
export const DAY_TIME_INFO: Record<DayTime, { label: string; at: string }> = { morning: { label: 'Morning', at: '07:00' }, midday: { label: 'Midday', at: '12:30' }, evening: { label: 'Evening', at: '18:00' } };

/** Areas a user can ask the planner to go easy on. */
export const JOINTS = ['knee', 'lower-back', 'shoulder', 'wrist', 'elbow', 'hip', 'ankle', 'neck'] as const;
export type Joint = (typeof JOINTS)[number];
export const JOINT_LABEL: Record<Joint, string> = {
  knee: 'Knees', 'lower-back': 'Lower back', shoulder: 'Shoulders', wrist: 'Wrists', elbow: 'Elbows', hip: 'Hips',
  ankle: 'Ankles', neck: 'Neck',
};

export const DIETS = ['everything', 'pescatarian', 'vegetarian', 'vegan'] as const;
export type Diet = (typeof DIETS)[number];
export const DIET_LABEL: Record<Diet, string> = {
  everything: 'I eat everything', pescatarian: 'Pescatarian', vegetarian: 'Vegetarian', vegan: 'Vegan',
};

export const ALLERGENS = ['milk', 'egg', 'fish', 'shellfish', 'tree-nut', 'peanut', 'wheat', 'soy', 'sesame'] as const;
export type Allergen = (typeof ALLERGENS)[number];
export const ALLERGEN_LABEL: Record<Allergen, string> = {
  milk: 'Milk', egg: 'Eggs', fish: 'Fish', shellfish: 'Shellfish', 'tree-nut': 'Tree nuts', peanut: 'Peanuts',
  wheat: 'Wheat and gluten', soy: 'Soy', sesame: 'Sesame',
};

export const MEALS = ['breakfast', 'lunch', 'dinner', 'snack'] as const;
export type Meal = (typeof MEALS)[number];
export const MEAL_LABEL: Record<Meal, string> = { breakfast: 'Breakfast', lunch: 'Lunch', dinner: 'Dinner', snack: 'Snacks' };

export const ACTIVITY_TYPES = [
  'run', 'walk', 'ride', 'hike', 'swim', 'row', 'elliptical', 'stairs', 'yoga', 'sport', 'other',
] as const;
export type ActivityType = (typeof ACTIVITY_TYPES)[number];
export const ACTIVITY_LABEL: Record<ActivityType, string> = {
  run: 'Run', walk: 'Walk', ride: 'Ride', hike: 'Hike', swim: 'Swim', row: 'Row', elliptical: 'Elliptical',
  stairs: 'Stairs', yoga: 'Yoga', sport: 'Sport', other: 'Activity',
};
