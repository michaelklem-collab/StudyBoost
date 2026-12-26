import type { Allergen, Diet, Meal } from '../model/enums.ts';
import { addNutrition, allergensIn, commonFood, fitsDiet, scale, type Food, type Nutrition } from './index.ts';

export type RecipeTag = 'quick' | 'budget' | 'high-protein' | 'high-fibre' | 'batch' | 'no-cook' | 'one-pan' | 'before' | 'after';
export const RECIPE_TAG_LABEL: Record<RecipeTag, string> = {
  quick: '15 min or less', budget: 'Low cost', 'high-protein': 'High protein', 'high-fibre': 'High fibre', batch: 'Cook once, eat twice',
  'no-cook': 'No cooking', 'one-pan': 'One pan', before: 'Good before training', after: 'Good after training',
};

export interface Ingredient { food: string; grams: number; label: string }
export interface Recipe {
  id: string;
  name: string;
  meals: Meal[];
  minutes: number;
  servings: number;
  /** 1 low, 2 medium, 3 higher. */
  cost: 1 | 2 | 3;
  tags: RecipeTag[];
  ingredients: Ingredient[];
  steps: string[];
  tip: string;
  perServing: Nutrition;
  diets: Diet[];
  allergens: Allergen[];
}

type Row = [id: string, name: string, meals: string, minutes: number, servings: number, cost: 1 | 2 | 3, tags: string, ingredients: string, steps: string, tip: string];

/** Ingredients read `food:grams:label`. Tags for time, cost, protein and fibre are worked out, not typed. */
const ROWS: Row[] = [
  // Breakfast
  ['overnight-oats', 'Berry overnight oats', 'breakfast', 5, 1, 1, 'no-cook batch before', 'oats:50:½ cup, milk-semi:150:⅔ cup, greek-yogurt:100:⅓ cup, chia:10:1 tbsp, frozen-berries:80:½ cup, honey:7:1 tsp', 'Stir everything except the berries in a jar.;;Top with the berries and chill overnight, or for at least 3 hours.;;Loosen with a splash of milk in the morning.', 'Make three jars at once; they keep for three days.'],
  ['pb-banana-porridge', 'Peanut butter banana porridge', 'breakfast', 8, 1, 1, 'one-pan before', 'oats:50:½ cup, milk-semi:250:1 cup, banana:118:1 medium, peanut-butter:16:1 tbsp, cinnamon:1:1 pinch', 'Simmer the oats and milk for 5 minutes, stirring.;;Mash in half the banana.;;Top with the rest, the peanut butter and cinnamon.', 'Easy to digest an hour or two before training.'],
  ['yogurt-bowl', 'Greek yogurt crunch bowl', 'breakfast snack', 4, 1, 2, 'no-cook after', 'greek-yogurt:200:¾ cup, granola:40:⅓ cup, blueberries:80:½ cup, pumpkin-seeds:10:1 tbsp, honey:7:1 tsp', 'Spoon the yogurt into a bowl.;;Top with granola, blueberries and seeds.;;Finish with honey.', 'Swap in whatever fruit is in season.'],
  ['veggie-scramble', 'Veggie scramble on toast', 'breakfast lunch', 10, 1, 1, 'one-pan after', 'egg:150:3 large, spinach:40:1 big handful, cherry-tomatoes:80:8 tomatoes, mushrooms:70:1 cup, bread-whole:64:2 slices, olive-oil:7:½ tbsp', 'Cook the mushrooms and tomatoes in the oil for 4 minutes.;;Add spinach until it wilts.;;Pour in beaten eggs and stir gently until just set.;;Serve on toast.', 'Take the eggs off the heat while they still look a little soft.'],
  ['avocado-egg-toast', 'Avocado egg toast', 'breakfast', 10, 1, 2, '', 'sourdough:80:2 small slices, avocado:75:½ avocado, egg:100:2 large, lemon-juice:5:1 tsp, cherry-tomatoes:50:5 tomatoes', 'Poach or boil the eggs for 6 minutes.;;Mash the avocado with lemon and a pinch of salt.;;Pile it on toast with the tomatoes and eggs.', 'Chilli flakes are excellent here.'],
  ['tofu-scramble', 'Smoky tofu scramble', 'breakfast', 12, 1, 1, 'one-pan after', 'tofu:180:½ block, bell-pepper:80:⅔ pepper, onion:50:½ onion, spinach:40:1 big handful, olive-oil:7:½ tbsp, turmeric:1:¼ tsp, paprika:2:1 tsp, soy-sauce:5:1 tsp, bread-whole:64:2 slices', 'Soften the onion and pepper in the oil for 5 minutes.;;Crumble in the tofu with the spices and cook for 4 minutes.;;Stir in spinach and soy sauce.;;Serve with toast.', 'Press the tofu in a clean towel first for a firmer bite.'],
  ['berry-protein-smoothie', 'Berry protein smoothie', 'breakfast snack', 4, 1, 2, 'no-cook after', 'frozen-berries:140:1 cup, banana:59:½ banana, whey-protein:30:1 scoop, oats:25:¼ cup, milk-semi:250:1 cup', 'Blend everything until smooth.;;Add a splash of water if it is too thick.', 'The oats make it a meal rather than a drink.'],
  ['green-smoothie', 'Green mango smoothie', 'breakfast snack', 4, 1, 2, 'no-cook before', 'mango:120:¾ cup, spinach:40:1 big handful, banana:59:½ banana, soy-milk:250:1 cup, flaxseed:7:1 tbsp, ginger:4:1 small piece', 'Blend the spinach and milk first.;;Add everything else and blend until smooth.', 'Frozen mango makes it cold without ice.'],
  ['shakshuka', 'Shakshuka', 'breakfast dinner', 25, 2, 1, 'one-pan', 'canned-tomatoes:400:1 can, egg:200:4 large, bell-pepper:119:1 pepper, onion:110:1 onion, garlic:6:2 cloves, olive-oil:13:1 tbsp, cumin:2:1 tsp, paprika:2:1 tsp, feta:40:¼ cup, sourdough:100:2 slices', 'Soften the onion and pepper in the oil for 8 minutes.;;Add garlic and spices, then the tomatoes. Simmer for 8 minutes.;;Make four wells, crack in the eggs, cover and cook for 5 minutes.;;Crumble over feta and serve with bread.', 'The sauce keeps for days; just add fresh eggs.'],
  ['banana-oat-pancakes', 'Banana oat pancakes', 'breakfast', 15, 1, 1, 'before', 'banana:118:1 medium, egg:100:2 large, oats:40:½ cup, cinnamon:1:1 pinch, vegetable-oil:5:1 tsp, greek-yogurt:80:⅓ cup, strawberries:80:½ cup', 'Blend banana, eggs, oats and cinnamon into a batter.;;Fry small pancakes in the oil for 2 minutes a side.;;Top with yogurt and strawberries.', 'Let the batter stand for 5 minutes so it thickens.'],
  ['cottage-cheese-bowl', 'Cottage cheese and peach bowl', 'breakfast snack', 4, 1, 1, 'no-cook after', 'cottage-cheese:200:¾ cup, peach:150:1 peach, walnuts:15:1 small handful, honey:7:1 tsp', 'Slice the peach.;;Spoon over the cottage cheese.;;Top with walnuts and honey.', 'Tinned peaches in juice work all year.'],
  ['breakfast-burrito', 'Black bean breakfast burrito', 'breakfast lunch', 12, 1, 1, 'after', 'tortilla-whole:72:1 large wrap, egg:100:2 large, black-beans:86:½ cup, cheddar:20:1 slice, salsa:60:¼ cup, spinach:20:1 handful, olive-oil:5:1 tsp', 'Warm the beans with the salsa.;;Scramble the eggs in the oil.;;Fill the wrap with everything and fold.;;Toast it seam-side down for a minute.', 'Wrap in foil and freeze for up to a month.'],
  ['chia-pudding', 'Coconut chia pudding', 'breakfast snack', 5, 1, 2, 'no-cook batch', 'chia:30:2½ tbsp, soy-milk:200:¾ cup, mango:100:⅔ cup, maple-syrup:7:1 tsp, vanilla:2:½ tsp', 'Whisk chia, milk, syrup and vanilla.;;Whisk again after 10 minutes to break up clumps.;;Chill overnight and top with mango.', 'Keeps for four days in the fridge.'],
  ['salmon-bagel', 'Smoked salmon bagel', 'breakfast lunch', 5, 1, 3, 'no-cook', 'bagel:105:1 bagel, salmon-smoked:70:3 slices, cream-cheese:30:2 tbsp, cucumber:50:¼ cucumber, lemon-juice:5:1 tsp', 'Toast the bagel.;;Spread with cream cheese.;;Layer salmon and cucumber, then squeeze over lemon.', 'Greek yogurt and chives stand in well for cream cheese.'],
  ['baked-oats', 'Blueberry baked oats', 'breakfast', 35, 4, 1, 'batch before', 'oats:200:2 cups, milk-semi:400:1⅔ cups, egg:100:2 large, blueberries:200:1⅓ cups, banana:118:1 medium, baking-powder:4:1 tsp, cinnamon:2:1 tsp, maple-syrup:40:2 tbsp', 'Heat the oven to 180°C (350°F).;;Mash the banana and mix with everything except half the berries.;;Pour into a dish and scatter over the rest.;;Bake for 30 minutes until set.', 'Cut into four and reheat through the week.'],
  ['savory-oats', 'Savoury oats with egg and greens', 'breakfast', 12, 1, 1, '', 'oats:50:½ cup, veg-stock:300:1¼ cups, egg:100:2 large, kale:40:2 cups, sesame-oil:4:1 tsp, soy-sauce:5:1 tsp, green-onion:15:1 stalk', 'Simmer the oats in the stock for 6 minutes.;;Stir in the kale until it wilts.;;Top with a fried or soft-boiled egg, soy, sesame oil and spring onion.', 'Think of it as a quicker risotto.'],
  ['apple-walnut-porridge', 'Apple and walnut porridge', 'breakfast', 10, 1, 1, 'one-pan before', 'oats:55:½ cup, soy-milk:280:1¼ cups, apple:182:1 medium, walnuts:15:1 small handful, cinnamon:2:1 tsp, maple-syrup:7:1 tsp', 'Grate half the apple into the oats and milk and simmer for 6 minutes.;;Stir in the cinnamon.;;Top with the rest of the apple, walnuts and syrup.', 'Grated apple sweetens it and saves on syrup.'],
  ['peanut-banana-toast', 'Peanut butter and banana toast', 'breakfast snack', 5, 1, 1, 'no-cook before', 'bread-whole:64:2 slices, peanut-butter:32:2 tbsp, banana:118:1 medium, chia:6:½ tbsp', 'Toast the bread.;;Spread with peanut butter.;;Top with sliced banana and chia.', 'Five minutes, and it holds you until lunch.'],
  // Lunch
  ['chicken-burrito-bowl', 'Chicken burrito bowl', 'lunch dinner', 25, 2, 2, 'batch after', 'chicken-breast-raw:300:2 small breasts, rice-dry:120:⅔ cup, black-beans:240:1 can, sweetcorn:120:¾ cup, avocado:75:½ avocado, salsa:130:½ cup, lime-juice:30:1 lime, chili-powder:3:1 tsp, olive-oil:9:2 tsp', 'Cook the rice.;;Rub the chicken with chilli powder and oil and pan-fry for 6 minutes a side.;;Warm the beans and corn.;;Slice the chicken and build the bowls with salsa, avocado and lime.', 'Keep the avocado separate if you are packing it for tomorrow.'],
  ['lentil-soup-home', 'Hearty lentil soup', 'lunch dinner', 40, 4, 1, 'batch one-pan', 'lentils-dry:250:1¼ cups, carrot:180:3 carrots, celery:80:2 stalks, onion:110:1 onion, garlic:9:3 cloves, canned-tomatoes:400:1 can, veg-stock:1000:4 cups, olive-oil:13:1 tbsp, cumin:4:2 tsp, spinach:100:3 cups', 'Soften the onion, carrot and celery in the oil for 8 minutes.;;Add garlic and cumin for a minute.;;Add lentils, tomatoes and stock. Simmer for 25 minutes.;;Stir in the spinach and season.', 'Freezes beautifully. A squeeze of lemon at the end lifts it.'],
  ['tuna-bean-salad', 'Tuna and white bean salad', 'lunch', 10, 2, 1, 'no-cook after', 'tuna:240:2 cans, white-beans:240:1 can, red-onion:40:¼ onion, cherry-tomatoes:150:1 cup, arugula:60:3 cups, olive-oil:20:1½ tbsp, lemon-juice:30:2 tbsp, parsley:15:1 handful', 'Drain the tuna and beans.;;Toss with sliced onion, halved tomatoes and parsley.;;Dress with oil and lemon and serve on the leaves.', 'Better after an hour in the fridge.'],
  ['chickpea-sandwich', 'Smashed chickpea sandwich', 'lunch', 10, 2, 1, 'no-cook', 'chickpeas:240:1 can, greek-yogurt:60:¼ cup, celery:40:1 stalk, mustard:10:2 tsp, lemon-juice:15:1 tbsp, bread-whole:128:4 slices, romaine:60:4 leaves', 'Roughly mash the chickpeas.;;Mix with yogurt, chopped celery, mustard and lemon.;;Pile onto bread with lettuce.', 'Use soy yogurt to make it vegan.'],
  ['hummus-wrap', 'Crunchy hummus wrap', 'lunch', 6, 1, 1, 'no-cook', 'tortilla-whole:72:1 large wrap, hummus:62:¼ cup, carrot:61:1 carrot, cucumber:75:¼ cucumber, bell-pepper:60:½ pepper, mixed-greens:30:1 cup, feta:20:2 tbsp', 'Spread the wrap with hummus.;;Add sliced vegetables, leaves and feta.;;Roll tightly and cut in half.', 'Leave out the feta or use avocado to keep it vegan.'],
  ['quinoa-black-bean-salad', 'Quinoa black bean salad', 'lunch', 25, 3, 1, 'batch', 'quinoa-dry:150:¾ cup, black-beans:240:1 can, sweetcorn:160:1 cup, bell-pepper:119:1 pepper, red-onion:40:¼ onion, lime-juice:30:1 lime, olive-oil:20:1½ tbsp, cilantro:15:1 handful, cumin:2:1 tsp', 'Cook the quinoa for 15 minutes and let it cool.;;Whisk lime, oil and cumin.;;Toss everything together.', 'Add chicken, tofu or a boiled egg for more protein.'],
  ['greek-chicken-pita', 'Greek chicken pita', 'lunch dinner', 20, 2, 2, 'after', 'chicken-thigh-raw:300:3 thighs, pita:128:2 pitas, greek-yogurt:120:½ cup, cucumber:100:⅓ cucumber, tomato:123:1 tomato, red-onion:30:¼ onion, oregano:2:2 tsp, lemon-juice:15:1 tbsp, olive-oil:9:2 tsp, garlic:3:1 clove', 'Coat the chicken with oil, oregano and half the lemon.;;Pan-fry for 6 minutes a side and slice.;;Grate the cucumber into the yogurt with garlic and the rest of the lemon.;;Fill warm pitas with everything.', 'The yogurt sauce is good on almost anything.'],
  ['soba-edamame-salad', 'Sesame soba and edamame salad', 'lunch', 15, 2, 2, 'before', 'soba-dry:140:2 bundles, edamame:155:1 cup, carrot:122:2 carrots, cucumber:100:⅓ cucumber, red-cabbage:89:1 cup, soy-sauce:30:2 tbsp, sesame-oil:9:2 tsp, lime-juice:15:1 tbsp, sesame-seeds:9:1 tbsp, honey:7:1 tsp', 'Cook the noodles and edamame together for 4 minutes, then rinse cold.;;Whisk soy, sesame oil, lime and honey.;;Toss with shredded vegetables and seeds.', 'Many soba noodles contain wheat; check the label if that matters.'],
  ['turkey-avocado-wrap', 'Turkey avocado wrap', 'lunch', 5, 1, 2, 'no-cook after', 'tortilla-whole:72:1 large wrap, turkey-slices:100:5 slices, avocado:50:⅓ avocado, tomato:60:½ tomato, romaine:40:3 leaves, mustard:5:1 tsp', 'Mash the avocado and mustard onto the wrap.;;Layer turkey, tomato and lettuce.;;Roll and cut.', 'Add a piece of fruit and lunch is done.'],
  ['egg-fried-rice', 'Quick egg fried rice', 'lunch dinner', 12, 2, 1, 'one-pan', 'rice-white:400:2½ cups cooked, egg:200:4 large, peas:160:1 cup, carrot:61:1 carrot, green-onion:45:3 stalks, soy-sauce:20:4 tsp, sesame-oil:5:1 tsp, vegetable-oil:14:1 tbsp, garlic:6:2 cloves', 'Scramble the eggs in half the oil and set aside.;;Stir-fry carrot, peas and garlic for 3 minutes.;;Add cold rice and fry until hot.;;Stir in egg, soy, sesame oil and spring onion.', 'Cold, day-old rice fries best. Cool leftovers quickly and chill them.'],
  ['sweet-potato-quesadilla', 'Sweet potato and black bean quesadilla', 'lunch dinner', 20, 2, 1, '', 'sweet-potato:260:2 medium, black-beans:120:½ can, tortilla-whole:144:2 large wraps, cheddar:60:½ cup grated, chili-powder:3:1 tsp, salsa:65:¼ cup, greek-yogurt:60:¼ cup', 'Microwave the sweet potato for 6 minutes and mash.;;Mix with beans and chilli powder.;;Spread on half of each wrap, add cheese and fold.;;Toast in a dry pan for 3 minutes a side. Serve with salsa and yogurt.', 'Freeze the filling in portions.'],
  ['sardine-toast', 'Lemony sardines on toast', 'lunch breakfast', 6, 1, 1, 'after', 'sardines:90:1 can, rye-bread:64:2 slices, lemon-juice:10:2 tsp, tomato:60:½ tomato, parsley:5:1 small handful, mustard:5:1 tsp', 'Mash the sardines with lemon and mustard.;;Toast the bread and add tomato.;;Top with sardines and parsley.', 'One of the cheapest ways to get omega-3 and vitamin D.'],
  ['couscous-roast-veg', 'Roast vegetable couscous with feta', 'lunch dinner', 35, 3, 2, 'batch', 'couscous-dry:180:1 cup, zucchini:196:1 medium, bell-pepper:238:2 peppers, red-onion:140:1 onion, chickpeas:240:1 can, feta:75:½ cup, olive-oil:27:2 tbsp, lemon-juice:30:2 tbsp, paprika:4:2 tsp', 'Heat the oven to 200°C (400°F).;;Roast chopped vegetables and chickpeas with oil and paprika for 25 minutes.;;Pour 250 ml boiling water over the couscous, cover for 5 minutes and fluff.;;Toss together with lemon and feta.', 'Good hot or cold.'],
  ['falafel-bowl', 'Falafel grain bowl', 'lunch dinner', 20, 2, 2, '', 'falafel:140:8 pieces, bulgur-dry:100:⅔ cup, hummus:80:⅓ cup, cucumber:100:⅓ cucumber, tomato:123:1 tomato, red-cabbage:89:1 cup, tahini:20:4 tsp, lemon-juice:20:4 tsp', 'Cook the bulgur for 12 minutes.;;Heat the falafel.;;Whisk tahini, lemon and a little water.;;Build the bowls and drizzle.', 'Leftover falafel crisps up well in a dry pan.'],
  ['chicken-noodle-soup-home', 'Chicken noodle soup', 'lunch dinner', 30, 4, 1, 'batch one-pan', 'chicken-thigh-raw:440:4 thighs, egg-noodles-dry:160:3 cups, carrot:180:3 carrots, celery:120:3 stalks, onion:110:1 onion, garlic:6:2 cloves, chicken-stock:1500:6 cups, olive-oil:9:2 tsp, parsley:15:1 handful', 'Soften the vegetables in the oil for 6 minutes.;;Add stock and chicken. Simmer for 15 minutes.;;Lift out the chicken, shred it and return it.;;Add noodles for 6 minutes and finish with parsley.', 'Store noodles separately so they do not swell.'],
  ['tomato-lentil-pasta', 'One-pot tomato lentil pasta', 'lunch dinner', 25, 3, 1, 'one-pan before', 'pasta-dry:200:2 cups, red-lentils-dry:100:½ cup, canned-tomatoes:400:1 can, veg-stock:700:3 cups, onion:110:1 onion, garlic:9:3 cloves, spinach:100:3 cups, olive-oil:13:1 tbsp, parmesan:30:⅓ cup, oregano:2:2 tsp', 'Soften onion and garlic in the oil.;;Add everything except spinach and cheese.;;Simmer for 14 minutes, stirring often.;;Stir in spinach and top with parmesan.', 'The lentils disappear into the sauce and bring protein and fibre.'],
  // Dinner
  ['salmon-tray', 'Salmon, sweet potato and broccoli tray', 'dinner', 35, 2, 3, 'one-pan after', 'salmon-raw:300:2 fillets, sweet-potato:360:2 large, broccoli:250:½ head, olive-oil:18:4 tsp, lemon-juice:15:1 tbsp, paprika:2:1 tsp, garlic:3:1 clove', 'Heat the oven to 200°C (400°F).;;Roast cubed sweet potato with half the oil and paprika for 15 minutes.;;Add broccoli and salmon with the rest of the oil and garlic.;;Roast for 14 minutes and finish with lemon.', 'Salmon is done when it flakes easily.'],
  ['chicken-stir-fry', 'Ginger chicken stir-fry', 'dinner', 20, 2, 2, 'one-pan after', 'chicken-breast-raw:300:2 small breasts, stir-fry-veg:300:2½ cups, bell-pepper:119:1 pepper, rice-dry:130:¾ cup, soy-sauce:30:2 tbsp, ginger:12:2 tbsp, garlic:6:2 cloves, honey:10:½ tbsp, vegetable-oil:14:1 tbsp, cornstarch:5:2 tsp', 'Start the rice.;;Stir-fry sliced chicken in the oil over high heat for 5 minutes.;;Add ginger, garlic and vegetables for 4 minutes.;;Mix soy, honey, cornstarch and a splash of water, add and toss until glossy.', 'Keep the pan hot and do not crowd it.'],
  ['turkey-chili', 'Turkey and bean chilli', 'dinner lunch', 40, 4, 2, 'batch one-pan after', 'turkey-mince:500:1 pack, kidney-beans:240:1 can, black-beans:240:1 can, canned-tomatoes:800:2 cans, onion:150:1 large, bell-pepper:238:2 peppers, garlic:9:3 cloves, olive-oil:13:1 tbsp, chili-powder:9:1 tbsp, cumin:4:2 tsp, cocoa:5:1 tbsp', 'Brown the turkey in the oil.;;Add onion, pepper and garlic for 6 minutes.;;Stir in the spices, then the tomatoes and beans.;;Simmer for 25 minutes.', 'Even better the next day. Serve with rice or a baked potato.'],
  ['beef-broccoli-noodles', 'Beef and broccoli noodles', 'dinner', 20, 2, 3, 'one-pan after', 'steak-raw:260:2 small steaks, rice-noodles-dry:130:2 nests, broccoli:250:½ head, soy-sauce:30:2 tbsp, garlic:9:3 cloves, ginger:6:1 tbsp, vegetable-oil:14:1 tbsp, honey:10:½ tbsp, sesame-seeds:6:2 tsp', 'Soak the noodles.;;Sear thinly sliced beef in half the oil for 2 minutes and set aside.;;Stir-fry broccoli with a splash of water for 4 minutes, then add garlic and ginger.;;Toss everything with soy and honey and top with seeds.', 'Slice the beef across the grain so it stays tender.'],
  ['chickpea-spinach-curry', 'Chickpea and spinach curry', 'dinner lunch', 25, 3, 1, 'batch one-pan', 'chickpeas:480:2 cans, spinach:200:1 bag, canned-tomatoes:400:1 can, coconut-milk:200:½ can, onion:150:1 large, garlic:9:3 cloves, ginger:12:2 tbsp, curry-powder:12:2 tbsp, vegetable-oil:14:1 tbsp, rice-dry:180:1 cup', 'Soften the onion in the oil for 8 minutes.;;Add garlic, ginger and curry powder for a minute.;;Add tomatoes, coconut milk and chickpeas. Simmer for 12 minutes.;;Stir in spinach and serve with rice.', 'The other half of the coconut milk freezes well.'],
  ['red-lentil-dal', 'Red lentil dal with rice', 'dinner lunch', 30, 4, 1, 'batch one-pan before', 'red-lentils-dry:300:1½ cups, rice-dry:240:1⅓ cups, onion:150:1 large, tomato:246:2 tomatoes, garlic:12:4 cloves, ginger:12:2 tbsp, turmeric:3:1 tsp, cumin:4:2 tsp, vegetable-oil:28:2 tbsp, cilantro:15:1 handful, lemon-juice:15:1 tbsp', 'Simmer the lentils with turmeric in 1 litre of water for 18 minutes.;;Fry the onion until golden, then add garlic, ginger, cumin and tomato.;;Stir into the lentils with lemon.;;Serve over rice with cilantro.', 'One of the cheapest filling dinners there is.'],
  ['shrimp-tomato-pasta', 'Garlic shrimp and tomato pasta', 'dinner', 20, 2, 3, 'after', 'pasta-dry:180:2 servings, shrimp-raw:250:2 cups, cherry-tomatoes:300:2 cups, garlic:12:4 cloves, olive-oil:20:1½ tbsp, spinach:80:2½ cups, lemon-juice:15:1 tbsp, parsley:10:1 handful', 'Cook the pasta and save a cup of the water.;;Cook garlic and tomatoes in the oil until they burst.;;Add shrimp for 3 minutes until pink.;;Toss with pasta, spinach, lemon and a splash of the water.', 'Frozen shrimp are fine; thaw them in cold water.'],
  ['peanut-tofu-noodles', 'Peanut tofu noodles', 'dinner lunch', 20, 2, 1, 'after', 'tofu:300:¾ block, rice-noodles-dry:130:2 nests, peanut-butter:48:3 tbsp, soy-sauce:30:2 tbsp, lime-juice:30:1 lime, carrot:122:2 carrots, red-cabbage:120:1⅓ cups, vegetable-oil:14:1 tbsp, honey:7:1 tsp, garlic:3:1 clove', 'Fry cubed tofu in the oil until golden, about 8 minutes.;;Cook and rinse the noodles.;;Whisk peanut butter, soy, lime, honey, garlic and warm water.;;Toss with shredded vegetables.', 'Use maple syrup instead of honey to make it vegan.'],
  ['chicken-fajita-tray', 'Chicken fajita tray', 'dinner', 30, 3, 2, 'one-pan after', 'chicken-breast-raw:450:3 small breasts, bell-pepper:357:3 peppers, onion:150:1 large, olive-oil:20:1½ tbsp, chili-powder:6:2 tsp, cumin:4:2 tsp, tortilla-corn:216:9 small, greek-yogurt:120:½ cup, avocado:100:⅔ avocado, lime-juice:30:1 lime', 'Heat the oven to 220°C (425°F).;;Toss sliced chicken and vegetables with oil and spices.;;Roast for 18 minutes.;;Serve in warm tortillas with yogurt, avocado and lime.', 'Leftovers make tomorrow’s lunch bowl.'],
  ['lentil-bolognese', 'Beef and lentil bolognese', 'dinner', 40, 4, 2, 'batch', 'beef-mince:350:¾ pack, lentils:200:1 cup cooked, canned-tomatoes:800:2 cans, tomato-paste:32:2 tbsp, onion:150:1 large, carrot:122:2 carrots, celery:80:2 stalks, garlic:9:3 cloves, olive-oil:9:2 tsp, pasta-dry:300:4 servings, oregano:2:2 tsp', 'Soften the vegetables in the oil for 8 minutes.;;Brown the beef.;;Add tomatoes, paste, lentils and oregano. Simmer for 25 minutes.;;Serve over pasta.', 'Half lentils means more fibre and a smaller bill.'],
  ['cod-white-beans', 'Baked cod with white beans', 'dinner', 25, 2, 2, 'one-pan after', 'cod-raw:320:2 fillets, white-beans:240:1 can, cherry-tomatoes:250:1⅔ cups, spinach:100:3 cups, garlic:6:2 cloves, olive-oil:18:4 tsp, lemon-juice:15:1 tbsp, sourdough:100:2 slices', 'Heat the oven to 200°C (400°F).;;Bake tomatoes, beans, garlic and oil for 10 minutes.;;Stir in spinach, sit the fish on top and bake for 12 minutes.;;Finish with lemon and mop up with bread.', 'Works with any white fish, fresh or frozen.'],
  ['veggie-chili', 'Three-bean veggie chilli', 'dinner lunch', 35, 4, 1, 'batch one-pan', 'kidney-beans:240:1 can, black-beans:240:1 can, pinto-beans:240:1 can, canned-tomatoes:800:2 cans, sweet-potato:260:2 medium, bell-pepper:119:1 pepper, onion:150:1 large, garlic:9:3 cloves, olive-oil:13:1 tbsp, chili-powder:9:1 tbsp, cumin:4:2 tsp', 'Soften the onion and pepper in the oil.;;Add garlic and spices for a minute.;;Add cubed sweet potato, tomatoes and beans.;;Simmer for 25 minutes.', 'Freeze in portions for busy nights.'],
  ['mushroom-barley', 'Mushroom barley risotto', 'dinner', 45, 3, 1, 'one-pan', 'barley-dry:220:1 cup, mushrooms:400:5 cups, onion:110:1 onion, garlic:9:3 cloves, veg-stock:900:3¾ cups, parmesan:45:½ cup, olive-oil:20:1½ tbsp, peas:160:1 cup, parsley:15:1 handful', 'Brown the mushrooms in the oil and set half aside.;;Add onion and garlic, then the barley.;;Add stock and simmer for 35 minutes, stirring now and then.;;Stir in peas, parmesan and parsley. Top with mushrooms.', 'Barley forgives you if you forget to stir.'],
  ['stuffed-peppers', 'Turkey stuffed peppers', 'dinner', 45, 2, 2, 'after', 'bell-pepper:357:3 peppers, turkey-mince:250:½ pack, rice-white:160:1 cup cooked, canned-tomatoes:200:½ can, onion:80:½ large, mozzarella:50:½ cup, olive-oil:9:2 tsp, oregano:2:2 tsp', 'Heat the oven to 200°C (400°F). Halve the peppers.;;Brown the turkey with the onion in the oil.;;Mix with rice, tomatoes and oregano and fill the peppers.;;Top with cheese and bake for 25 minutes.', 'Lentils work just as well as turkey.'],
  ['tempeh-rice-bowl', 'Sticky tempeh rice bowl', 'dinner lunch', 25, 2, 2, 'after', 'tempeh:200:1 block, rice-brown-dry:130:⅔ cup, broccoli:200:2 cups, carrot:122:2 carrots, soy-sauce:30:2 tbsp, maple-syrup:20:1 tbsp, vegetable-oil:14:1 tbsp, ginger:6:1 tbsp, sesame-seeds:6:2 tsp', 'Cook the rice.;;Fry sliced tempeh in the oil until golden.;;Add soy, maple and ginger and let it glaze.;;Serve with steamed vegetables and seeds.', 'Steam tempeh for 5 minutes first if you find it bitter.'],
  ['burger-wedges', 'Homemade burger and wedges', 'dinner', 40, 2, 2, '', 'beef-mince:250:½ pack, burger-bun:104:2 buns, potato:400:2 large, tomato:80:4 slices, romaine:40:2 leaves, cheddar:40:2 slices, olive-oil:13:1 tbsp, ketchup:34:2 tbsp, paprika:2:1 tsp', 'Heat the oven to 220°C (425°F).;;Toss potato wedges with oil and paprika and roast for 35 minutes.;;Shape two patties and fry for 4 minutes a side, adding cheese at the end.;;Build the burgers.', 'Burgers fit in a good week of eating. Enjoy it.'],
  ['coconut-fish-curry', 'Coconut fish curry', 'dinner', 25, 3, 2, 'one-pan', 'cod-raw:450:3 fillets, coconut-milk:300:¾ can, green-beans:200:2 cups, bell-pepper:119:1 pepper, onion:110:1 onion, curry-powder:12:2 tbsp, ginger:12:2 tbsp, garlic:6:2 cloves, vegetable-oil:9:2 tsp, lime-juice:15:1 tbsp, rice-dry:180:1 cup', 'Soften the onion, ginger and garlic in the oil.;;Add curry powder, coconut milk and vegetables. Simmer for 6 minutes.;;Slip in the fish and cook gently for 6 minutes.;;Finish with lime and serve with rice.', 'Do not stir once the fish is in or it will break up.'],
  ['chicken-traybake', 'Lemon chicken and potato traybake', 'dinner', 50, 4, 2, 'one-pan batch', 'chicken-thigh-raw:660:6 thighs, potato:700:4 medium, green-beans:300:3 cups, red-onion:140:1 onion, olive-oil:27:2 tbsp, lemon-juice:45:1 lemon, garlic:12:4 cloves, oregano:3:1 tbsp', 'Heat the oven to 200°C (400°F).;;Roast potato chunks and onion with half the oil for 15 minutes.;;Add chicken, garlic, oregano, lemon and the rest of the oil.;;Roast for 20 minutes, add the beans and roast for 10 more.', 'Shred leftovers into wraps.'],
  ['paneer-tikka', 'Paneer tikka skewers', 'dinner', 30, 2, 2, 'after', 'paneer:180:1 block, greek-yogurt:120:½ cup, bell-pepper:238:2 peppers, red-onion:140:1 onion, curry-powder:6:1 tbsp, lemon-juice:15:1 tbsp, vegetable-oil:9:2 tsp, naan:90:1 naan, mixed-greens:60:2 cups', 'Mix yogurt, curry powder and lemon and coat the paneer and vegetables.;;Thread onto skewers and brush with oil.;;Grill for 12 minutes, turning.;;Serve with half a naan each and salad.', 'Marinate in the morning if you remember.'],
  ['pork-apple-cabbage', 'Pork, apple and cabbage skillet', 'dinner', 25, 2, 2, 'one-pan after', 'pork-raw:300:1 small tenderloin, apple:182:1 apple, red-cabbage:250:3 cups, onion:80:½ large, olive-oil:13:1 tbsp, mustard:10:2 tsp, vinegar:15:1 tbsp, potato:350:2 medium', 'Boil the potatoes.;;Sear sliced pork in half the oil for 3 minutes a side and set aside.;;Cook onion, cabbage and apple in the rest for 10 minutes.;;Stir in mustard and vinegar and return the pork.', 'Pork is safe at 63°C (145°F) with a short rest.'],
  ['eggplant-chickpea-stew', 'Eggplant and chickpea stew', 'dinner lunch', 40, 3, 1, 'batch one-pan', 'eggplant:450:1 medium, chickpeas:240:1 can, canned-tomatoes:400:1 can, onion:110:1 onion, garlic:9:3 cloves, olive-oil:27:2 tbsp, cumin:4:2 tsp, cinnamon:1:1 pinch, couscous-dry:150:¾ cup, parsley:15:1 handful', 'Brown cubed eggplant in the oil for 8 minutes.;;Add onion, garlic and spices.;;Add tomatoes and chickpeas and simmer for 20 minutes.;;Serve with couscous and parsley.', 'A spoon of yogurt on top is lovely.'],
  ['baked-potato-tuna', 'Tuna and corn baked potato', 'dinner lunch', 12, 1, 1, 'before', 'potato-baked:299:1 large, tuna:120:1 can, sweetcorn:80:½ cup, greek-yogurt:60:¼ cup, green-onion:15:1 stalk, mixed-greens:40:1½ cups', 'Microwave the potato for 8 to 10 minutes, turning once.;;Mix tuna, corn, yogurt and spring onion.;;Split the potato and fill it. Serve with salad.', 'Crisp the skin in a hot oven for 10 minutes if you have time.'],
  ['tofu-coconut-curry', 'Green vegetable tofu curry', 'dinner', 25, 3, 2, 'one-pan', 'tofu:400:1 block, coconut-milk:250:⅔ can, broccoli:200:2 cups, green-beans:150:1½ cups, spinach:100:3 cups, curry-powder:12:2 tbsp, ginger:12:2 tbsp, garlic:6:2 cloves, vegetable-oil:9:2 tsp, rice-dry:180:1 cup, lime-juice:15:1 tbsp', 'Fry ginger, garlic and curry powder in the oil for a minute.;;Add coconut milk and a cup of water, then the vegetables for 5 minutes.;;Add tofu and spinach for 3 minutes.;;Finish with lime and serve with rice.', 'Any green vegetables that need using up will do.'],
  // Snacks
  ['apple-peanut-butter', 'Apple and peanut butter', 'snack', 2, 1, 1, 'no-cook before', 'apple:182:1 medium, peanut-butter:32:2 tbsp', 'Slice the apple.;;Dip.', 'Almond or sunflower butter work the same way.'],
  ['hummus-veg', 'Hummus and vegetable sticks', 'snack', 5, 1, 1, 'no-cook', 'hummus:62:¼ cup, carrot:61:1 carrot, cucumber:75:¼ cucumber, bell-pepper:60:½ pepper', 'Cut the vegetables into sticks.;;Serve with hummus.', 'Cut a few days’ worth at once and keep them in water in the fridge.'],
  ['yogurt-berries', 'Yogurt with berries and seeds', 'snack', 2, 1, 1, 'no-cook after', 'greek-yogurt:170:¾ cup, raspberries:80:⅔ cup, pumpkin-seeds:9:1 tbsp', 'Top the yogurt with berries and seeds.', 'Frozen berries turn it into something like ice cream.'],
  ['energy-balls', 'Date and oat energy balls', 'snack', 15, 6, 1, 'no-cook batch before', 'dates:150:6 dates, oats:120:1½ cups, peanut-butter:64:4 tbsp, cocoa:15:3 tbsp, chia:12:1 tbsp', 'Blend the dates with 2 tbsp of warm water.;;Mix in everything else.;;Roll into 12 balls. Two make a serving.', 'They keep for two weeks in the fridge.'],
  ['edamame-bowl', 'Salted edamame', 'snack', 5, 1, 1, 'after', 'edamame:155:1 cup, lime-juice:5:1 tsp, salt:0.5:1 pinch', 'Steam or microwave from frozen for 4 minutes.;;Add lime and salt.', 'Almost as much protein as three eggs.'],
  ['cottage-toast', 'Cottage cheese and tomato toast', 'snack breakfast', 5, 1, 1, 'after', 'bread-whole:32:1 slice, cottage-cheese:113:½ cup, tomato:60:½ tomato, basil:3:a few leaves', 'Toast the bread.;;Top with cottage cheese, tomato and basil.', 'Also good with cucumber and black pepper.'],
  ['protein-shake', 'Banana protein shake', 'snack', 3, 1, 2, 'no-cook after', 'whey-protein:30:1 scoop, banana:118:1 medium, milk-semi:300:1¼ cups', 'Blend until smooth.', 'Handy after training, but a normal meal does the same job.'],
  ['eggs-fruit', 'Boiled eggs and fruit', 'snack', 10, 1, 1, 'after', 'egg-boiled:100:2 eggs, clementine:148:2 fruit', 'Boil the eggs for 8 minutes and cool.;;Serve with fruit.', 'Boil six at a time; they keep for a week in the shell.'],
  ['rice-cakes-banana', 'Rice cakes with almond butter and banana', 'snack', 3, 1, 2, 'no-cook before', 'rice-cakes:27:3 cakes, almond-butter:24:1½ tbsp, banana:59:½ banana', 'Spread the rice cakes.;;Top with banana.', 'Light and quick when a session is less than an hour away.'],
  ['popcorn-mix', 'Popcorn and nut mix', 'snack', 6, 1, 1, '', 'popcorn:24:3 cups, almonds:20:1 small handful, raisins:20:2 tbsp', 'Pop the corn in a lidded pan or microwave.;;Mix with nuts and raisins.', 'Wholegrain, crunchy and very filling for its size.'],
  ['chocolate-almonds', 'Dark chocolate, almonds and orange', 'snack', 1, 1, 2, 'no-cook', 'dark-chocolate:20:2 squares, almonds:20:1 small handful, orange:140:1 medium', 'Peel the orange and enjoy slowly.', 'No food is off limits here.'],
  ['roast-chickpeas', 'Smoky roast chickpeas', 'snack', 35, 3, 1, 'batch', 'chickpeas:240:1 can, olive-oil:13:1 tbsp, paprika:4:2 tsp, salt:1:2 pinches', 'Heat the oven to 200°C (400°F).;;Dry the chickpeas well and toss with oil and spices.;;Roast for 28 minutes, shaking twice.', 'Best on the day they are made, while still crisp.'],
];

const DIET_ORDER: Diet[] = ['everything', 'pescatarian', 'vegetarian', 'vegan'];

export const nutritionOf = (items: readonly Ingredient[], find: (id: string) => Food | undefined = commonFood): Nutrition =>
  addNutrition(items.map((i) => scale(find(i.food)?.per100 ?? {}, i.grams / 100)));

export const flagsOf = (items: readonly Ingredient[], find: (id: string) => Food | undefined = commonFood): string[] =>
  [...new Set(items.flatMap((i) => find(i.food)?.flags ?? []))];

export function describeRecipe(r: Pick<Recipe, 'minutes' | 'servings' | 'cost' | 'ingredients'> & { tags?: RecipeTag[] }): Pick<Recipe, 'perServing' | 'diets' | 'allergens' | 'tags'> {
  const perServing = scale(nutritionOf(r.ingredients), 1 / r.servings);
  const flags = flagsOf(r.ingredients);
  const tags = new Set<RecipeTag>(r.tags ?? []);
  if (r.minutes <= 15) tags.add('quick');
  if (r.cost === 1) tags.add('budget');
  const { protein = 0, kcal = 0, fiber = 0 } = perServing;
  if (protein >= 25 || (kcal > 0 && kcal < 320 && protein >= 15)) tags.add('high-protein');
  if (fiber >= 8) tags.add('high-fibre');
  return { perServing, tags: [...tags], diets: DIET_ORDER.filter((d) => fitsDiet(flags, d)), allergens: allergensIn(flags) };
}

export const RECIPES: readonly Recipe[] = ROWS.map(([id, name, meals, minutes, servings, cost, tags, ing, steps, tip]) => {
  const ingredients = ing.split(', ').map((s): Ingredient => {
    const [food, grams, ...label] = s.split(':');
    return { food: food!, grams: Number(grams), label: label.join(':') };
  });
  const base = { minutes, servings, cost, ingredients, tags: tags.split(' ').filter(Boolean) as RecipeTag[] };
  return { id, name, meals: meals.split(' ') as Meal[], steps: steps.split(';;'), tip, ...base, ...describeRecipe(base) };
});
const recipeMap = new Map(RECIPES.map((r) => [r.id, r]));
export const recipeById = (id: string): Recipe | undefined => recipeMap.get(id);

/** Stand-ins for an ingredient: what to use, how much of it relative to the original, and what to expect. */
export const SWAPS: Record<string, [food: string, ratio: number, note: string][]> = {
  'milk-semi': [['soy-milk', 1, 'Closest plant milk for protein'], ['oat-milk', 1, 'Creamy, less protein'], ['almond-milk', 1, 'Light and nutty']],
  'milk-whole': [['soy-milk', 1, 'Closest plant milk for protein'], ['oat-milk', 1, 'Creamy, less protein']],
  'soy-milk': [['milk-semi', 1, 'Similar protein'], ['oat-milk', 1, 'Creamy, less protein']],
  'greek-yogurt': [['soy-yogurt', 1, 'Dairy free, a little less protein'], ['cottage-cheese', 1, 'Same protein, more texture']],
  'cottage-cheese': [['ricotta', 1, 'Smoother and milder'], ['tofu-silken', 1, 'Dairy free; blend it']],
  'cream-cheese': [['hummus', 1.2, 'Dairy free'], ['greek-yogurt', 1.2, 'Lighter, tangier']],
  cheddar: [['mozzarella', 1, 'Milder'], ['avocado', 1.5, 'Dairy free and creamy']],
  feta: [['avocado', 1.2, 'Dairy free'], ['olives', 0.8, 'Dairy free, keeps the salty bite'], ['halloumi', 1, 'Firmer, less tangy']],
  parmesan: [['pumpkin-seeds', 0.7, 'Dairy free; toast and crush them'], ['cheddar', 1, 'Milder']],
  mozzarella: [['cheddar', 0.9, 'Stronger flavour'], ['hummus', 1, 'Dairy free']],
  paneer: [['tofu', 1.2, 'Dairy free, similar bite'], ['halloumi', 1, 'Saltier']],
  egg: [['tofu', 1.3, 'For scrambles and fried rice, not baking'], ['chickpeas', 1, 'For salads and bowls']],
  'egg-boiled': [['edamame', 1, 'Similar protein, vegan'], ['cottage-cheese', 1.2, 'Similar protein']],
  'chicken-breast-raw': [['tofu', 1.2, 'Vegan; press and fry until golden'], ['chickpeas', 1.1, 'Vegan, more fibre'], ['turkey-mince', 1, 'Quicker to cook'], ['shrimp-raw', 1, 'Cook for only 3 minutes']],
  'chicken-thigh-raw': [['chicken-breast-raw', 1, 'Leaner; cook a little less'], ['chickpeas', 1, 'Vegan, more fibre'], ['tofu', 1.1, 'Vegan']],
  'turkey-mince': [['beef-mince', 1, 'Richer'], ['lentils', 1.2, 'Vegan, much more fibre'], ['chicken-breast-raw', 1, 'Chop it small']],
  'beef-mince': [['turkey-mince', 1, 'Leaner'], ['lentils', 1.2, 'Vegan, much more fibre']],
  'steak-raw': [['chicken-breast-raw', 1, 'Lower cost'], ['tofu', 1.3, 'Vegan']],
  'pork-raw': [['chicken-thigh-raw', 1, 'Similar cooking time'], ['tempeh', 0.8, 'Vegan, firm']],
  'turkey-slices': [['chicken-breast', 0.9, 'Less salty'], ['hummus', 0.7, 'Vegan'], ['tuna', 1, 'Pescatarian']],
  'salmon-raw': [['cod-raw', 1.1, 'Milder and leaner'], ['tofu', 1.2, 'Vegan'], ['chicken-thigh-raw', 1, 'Cook 10 minutes longer']],
  'salmon-smoked': [['avocado', 1, 'Vegan'], ['egg-boiled', 1.4, 'Vegetarian, lower cost']],
  tuna: [['chickpeas', 1.1, 'Vegan, lower cost'], ['chicken-breast', 0.9, 'Fish free'], ['sardines', 0.8, 'More omega-3']],
  sardines: [['mackerel', 1, 'Also rich in omega-3'], ['tuna', 1.1, 'Milder']],
  'cod-raw': [['salmon-raw', 0.9, 'Richer, more omega-3'], ['tofu', 1, 'Vegan']],
  'shrimp-raw': [['chicken-breast-raw', 1, 'Shellfish free'], ['white-beans', 1, 'Vegan'], ['cod-raw', 1.1, 'Shellfish free']],
  tofu: [['tempeh', 0.7, 'Firmer and nuttier'], ['chickpeas', 0.9, 'Soy free'], ['chicken-breast-raw', 0.8, 'If you eat meat']],
  tempeh: [['tofu', 1.3, 'Milder'], ['chickpeas', 1.1, 'Soy free']],
  'peanut-butter': [['almond-butter', 1, 'Peanut free'], ['tahini', 0.9, 'Nut free; a little bitter'], ['sunflower-seeds', 1, 'Nut free; blend into a paste']],
  'almond-butter': [['peanut-butter', 1, 'Lower cost'], ['tahini', 0.9, 'Nut free']],
  almonds: [['pumpkin-seeds', 1, 'Nut free'], ['walnuts', 1, 'Similar crunch']],
  walnuts: [['pumpkin-seeds', 1, 'Nut free'], ['almonds', 1, 'Similar crunch']],
  'bread-whole': [['rice-cakes', 0.4, 'Wheat free'], ['tortilla-corn', 0.8, 'Wheat free']],
  sourdough: [['potato', 2, 'Wheat free; boil or roast'], ['bread-whole', 1, 'More fibre']],
  'rye-bread': [['rice-cakes', 0.4, 'Wheat free'], ['bread-whole', 1, 'Easy to find']],
  'tortilla-whole': [['tortilla-corn', 1, 'Wheat free'], ['romaine', 1.5, 'Use big leaves as wraps']],
  pita: [['tortilla-corn', 0.9, 'Wheat free'], ['bread-whole', 1, 'Easy to find']],
  'pasta-dry': [['rice-noodles-dry', 1, 'Wheat free'], ['pasta-whole-dry', 1, 'More fibre'], ['quinoa-dry', 0.9, 'Wheat free, more protein']],
  'couscous-dry': [['quinoa-dry', 1, 'Wheat free, more protein'], ['bulgur-dry', 1, 'More fibre']],
  'bulgur-dry': [['quinoa-dry', 1, 'Wheat free'], ['rice-brown-dry', 1, 'Wheat free; cook for 25 minutes']],
  'barley-dry': [['rice-brown-dry', 1, 'Wheat and gluten free'], ['quinoa-dry', 0.9, 'Quicker, gluten free']],
  'soba-dry': [['rice-noodles-dry', 0.95, 'Wheat free']],
  'egg-noodles-dry': [['rice-noodles-dry', 1, 'Wheat and egg free'], ['pasta-dry', 1, 'Egg free']],
  'rice-dry': [['quinoa-dry', 0.9, 'More protein and fibre'], ['rice-brown-dry', 1, 'More fibre; cook for 25 minutes'], ['potato', 3, 'Boil or roast']],
  'soy-sauce': [['salt', 0.1, 'Soy and wheat free; add a splash of stock'], ['vinegar', 0.6, 'Soy free; add a pinch of salt']],
  honey: [['maple-syrup', 1, 'Vegan'], ['sugar', 0.8, 'Lower cost']],
  'whey-protein': [['soy-protein', 1, 'Vegan'], ['greek-yogurt', 6, 'Whole food; use less liquid']],
  hummus: [['avocado', 1, 'Sesame free'], ['white-beans', 1.2, 'Sesame free; mash with lemon and oil']],
  tahini: [['sunflower-seeds', 1, 'Sesame free; blend'], ['peanut-butter', 1, 'Sesame free']],
  'sesame-oil': [['olive-oil', 1, 'Sesame free'], ['vegetable-oil', 1, 'Sesame free']],
  'sesame-seeds': [['pumpkin-seeds', 1, 'Sesame free'], ['sunflower-seeds', 1, 'Sesame free']],
  'coconut-milk': [['greek-yogurt', 0.7, 'Lighter; stir in off the heat'], ['soy-milk', 0.9, 'Lighter; thicken with cornstarch']],
  falafel: [['chickpeas', 1.4, 'Roast with cumin'], ['tofu', 1.2, 'Fry with cumin and paprika']],
  'burger-bun': [['romaine', 1.5, 'Wheat free; wrap it'], ['english-muffin', 1.1, 'Same idea']],
  naan: [['rice-dry', 0.7, 'Wheat and milk free'], ['pita', 1, 'Milk free']],
  granola: [['oats', 0.9, 'Toast in a dry pan; less sugar'], ['mixed-nuts', 0.6, 'More filling']],
};

export const swapsFor = (food: string, opts: { diet?: Diet; avoid?: readonly Allergen[] } = {}) =>
  (SWAPS[food] ?? []).filter(([id]) => {
    const f = commonFood(id);
    return f && fitsDiet(f.flags ?? [], opts.diet ?? 'everything') && !(opts.avoid ?? []).some((a) => f.flags?.includes(a));
  }).map(([id, ratio, note]) => ({ food: commonFood(id)!, ratio, note }));
