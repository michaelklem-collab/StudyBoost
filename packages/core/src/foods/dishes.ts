import { searchFoods, type Food, type FoodTable } from './index.ts';

/**
 * Turns the name of a dish, as the photo recogniser says it, into a food with real values.
 * `close` is true when the food is the same dish, and false when it is only the nearest kind of thing.
 */
export interface DishFood { food: Food; grams: number; close: boolean }

const norm = (s: string) => s.toLowerCase().normalize('NFKD').replace(/[\u0300-\u036f]/g, '').replace(/[^a-z0-9]+/g, ' ').trim();
const stem = (w: string) => (w.length > 3 && w.endsWith('s') && !w.endsWith('ss') ? w.slice(0, -1) : w);

/** Dishes whose name in the food table is not the name people know them by. The number is a usual portion in grams. */
const SAME: Record<string, [name: string, grams: number]> = {
  lasagne: ['Lasagna with meat', 250], sushi: ['Sushi roll', 180], 'beef bourguignon': ['Stew, beef', 250], hamburger: ['Hamburger', 150], cheeseburger: ['Cheeseburger', 170], 'hot dog': ['Hot dog in a bun', 100], 
  'new york style pizza': ['Cheese pizza', 214], 'neapolitan pizza': ['Cheese pizza', 300], 'fried rice': ['Fried rice', 200], ramen: ['Soup, noodle, NFS', 400], 'pad thai': ['Pad Thai, NFS', 300],
  pho: ['Soup, pho, with meat', 500], paella: ['Paella, NFS', 250], burrito: ['Burrito, NFS', 300], taco: ['Beef taco', 200], quesadilla: ['Cheese quesadilla', 150], enchilada: ['Enchilada, NFS', 250], nachos: ['Nachos, NFS', 200], fajita: ['Fajita, NFS', 220], tamale: ['Tamale, NFS', 200],
  gyro: ['Gyro sandwich', 300], falafel: ['Falafel', 85], hummus: ['Hummus', 60], 'greek salad': ['Greek Salad, no dressing', 200], 'cobb salad': ['Cobb salad, no dressing', 250], 
  'macaroni and cheese': ['Mac and cheese', 230], omelette: ['Egg omelet or scrambled egg, NS as to fat', 120], 'eggs benedict': ['Egg, Benedict', 200], pancake: ['Pancakes', 120],
  waffle: ['Waffle', 75], 'french toast': ['French toast', 130], crepe: ['Crepe, NFS', 120], doughnut: ['Doughnut', 60], beignet: ['Doughnut', 60], cheesecake: ['Cheesecake, plain', 110], 'chocolate brownie': ['Brownie', 56], 
  'apple pie': ['Pie, apple', 125], churro: ['Churros', 60], baklava: ['Baklava', 60], 
  'fried chicken': ['Chicken wing, fried, coated, from raw', 150], 'buffalo wing': ['Chicken wing, fried, coated, from raw', 150], 'chicken nugget': ['Chicken nuggets', 96], 'clam chowder': ['Soup, New England clam chowder', 300], minestrone: ['Soup, minestrone', 300], 
  'miso soup': ['Soup, miso or tofu', 250], samosa: ['Samosa', 100], ratatouille: ['Ratatouille', 200], couscous: ['Couscous, cooked', 157], tabbouleh: ['Tabbouleh', 150], quiche: ['Quiche with meat, poultry or fish', 150], 'baked potato': ['Baked potato', 173], coleslaw: ['Coleslaw', 100], 
  'chili con carne': ['Chili with beans', 250], 'club sandwich': ['Club sandwich on white', 250], 'sweet and sour pork': ['Sweet and sour pork', 250], jiaozi: ['Dumpling, no meat', 150], spaghetti: ['Spaghetti sauce with meat', 250], 'breakfast sausage': ['Sausage', 60], 'puff puff': ['Doughnut', 60], strudel: ['Strudel, apple', 120], wrap: ['Sandwich wrap, NFS', 200], cornbread: ['Cornbread, made from home recipe', 65], meatball: ['Meatballs, NS as to type of meat, with sauce', 180], meatloaf: ['Meat loaf made with beef', 120], 'stuffed peppers': ['Stuffed pepper, with rice and meat', 200], 'hot chicken': ['Chicken wing, fried, coated, from raw', 150], poke: ['Fish, salmon, raw', 180], berliner: ['Doughnut', 60], caramel: ['Candies, caramels', 30], tostada: ['Beef taco', 150], 'butter cookie': ['Cookie, butter or sugar', 30], 'beef noodle soup': ['Soup, noodle, NFS', 400], taquito: ['Taquito, beef or pork', 150], wonton: ['Wonton, dumpling or pot sticker, steamed', 150], 'pork bones': ['Pork, ribs', 150], pastry: ['Danish pastry, with fruit', 70], pepperoni: ['Pepperoni pizza', 214], 'cheese sandwich': ['Grilled cheese sandwich', 120],
  macaron: ['Cookie, NFS', 30],
};
/** Usual grams of foods that come in slices, spoonfuls or small pieces. */
const SMALL: Record<string, number> = { tahini: 20, salami: 30, prosciutto: 30, mortadella: 30, fudge: 30, meringue: 30, escargot: 60, 'dulce de leche': 30, 'corn relish': 30, 'pico de gallo': 60, rusk: 30, challah: 50, 'rye bread': 50, puri: 40, popover: 60, barfi: 40, bolillo: 80, chorizo: 60, bratwurst: 85, kielbasa: 85, basbousa: 80, 'deviled egg': 60, 'marie biscuit': 30, idli: 120, scrapple: 60 };
/** What to count something as when the exact dish isn't in the table, by the kind of dish its name says it is. */
const KIND: [RegExp, name: string, grams: number][] = [
  [/chowder|soup|jjigae|\bsoto\b|bisque|broth/, 'Soup, NFS', 300], [/noodle|ramen|udon|soba|\bmein\b|\bmian\b|laksa/, 'Noodles, cooked', 250], [/burger/, 'Hamburger', 150], [/pizza/, 'Cheese pizza', 214], [/sandwich|\bsub\b|panini|\broll\b.*lobster|banh mi/, 'Sandwich, NFS', 200], [/burrito/, 'Burrito, NFS', 300], [/taco/, 'Taco, NFS', 200],
  [/salad|slaw/, 'Greek Salad, no dressing', 200], [/curry|masala|korma|rendang|butter chicken/, 'Chicken curry', 235], [/stew|ragout|goulash|casserole|tagine|hot ?pot/, 'Stew, NFS', 250], [/pudding|custard/, 'Pudding, flavors other than chocolate, NFS', 130], [/cheesecake/, 'Cheesecake, plain', 110], [/\bpies?\b/, 'Pie, NFS', 125], [/cake|torte|gateau|cupcake|strudel/, 'Cake or cupcake, NFS', 90],
  [/cookie|biscuit|shortbread/, 'Cookie, NFS', 30], [/ice cream|sundae|sorbet/, 'Ice cream', 132], [/pancake/, 'Pancakes', 120], [/dumpling|wonton|gyoza|momo/, 'Dumpling, no meat', 150], [/\brice\b|\bnasi\b|pilaf|risotto/, 'Fried rice', 200], [/spaghetti|pasta|penne|linguine|fettuccine|macaroni/, 'Pasta, cooked', 200], [/omelet|frittata/, 'Egg omelet or scrambled egg, NS as to fat', 120], [/\bsteak\b/, 'Steak, cooked', 200], [/kebab|kabab|satay/, 'Steak, cooked', 150],
];

export function dishFood(dish: string, table?: FoodTable | null): DishFood | undefined {
  const d = norm(dish);
  if (!d || d === 'patty') return undefined;
  const get = (name: string) => { const f = searchFoods(name, { table: table ?? null, limit: 8 }); return f.find((x) => x.name === name); };
  const same = SAME[d];
  const known = same && get(same[0]);
  if (known) return { food: known, grams: same[1], close: true };
  // The food has to be named after the dish, so "Pap" never becomes smoked paprika.
  const words = d.split(' ').map(stem);
  const hit = searchFoods(dish, { table: table ?? null, limit: 6 }).find((f) => {
    const name = norm(f.name).split(' ').map(stem);
    return words.every((w) => name.includes(w)) && (words.length > 1 || name.indexOf(words[0]!) < 3) && !/^[A-Z'’&.\d\s-]{4,},|\b(dry|raw|baby|sauce|dressing|mix|syrup|condensed)\b/.test(f.name);
  });
  const kind = KIND.find(([re]) => re.test(d));
  if (hit) { const p = hit.portions?.[0]; return { food: hit, grams: SMALL[d] ?? (p && p.grams >= 40 && p.grams !== 100 ? p.grams : kind?.[2] ?? (hit.name.startsWith('Soup') ? 300 : 150)), close: true }; }
  const like = kind && get(kind[1]);
  return like ? { food: like, grams: kind[2], close: false } : undefined;
}
