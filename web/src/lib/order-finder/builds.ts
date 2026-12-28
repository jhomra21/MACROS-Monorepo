// Orders that no single menu row describes. Every part is looked up by its exact row name, so a renamed
// ingredient fails the build instead of dropping out of the recipe.
import { totals, type Build, type Item, type Part } from './orders';

export type Lookup = (name: string) => Item;

export function chipotleBuild(item: Lookup): Build {
	const oneOf = (...names: string[]) => names.map(item);
	const optional = (...names: string[]) => [null, ...oneOf(...names)];

	return {
		formats: [
			{ name: 'Bowl', base: null },
			{ name: 'Burrito', base: [item('Flour Tortilla (burrito)'), 1] },
			{ name: 'Soft Tacos', base: [item('Flour Tortilla (taco)'), 3] },
			{ name: 'Crispy Tacos', base: [item('Crispy Corn Tortilla'), 3] },
		],
		slots: [
			oneOf('Barbacoa', 'Chicken', 'Carnitas', 'Steak', 'Sofritas'),
			optional('Cilantro-Lime White Rice', 'Cilantro-Lime Brown Rice'),
			optional('Black Beans', 'Pinto Beans'),
			optional('Fajita Vegetables'),
			oneOf(
				'Fresh Tomato Salsa',
				'Roasted Chili-Corn Salsa',
				'Tomatillo-Green Chili Salsa',
				'Tomatillo-Red Chili Salsa',
			),
			optional('Cheese', 'Sour Cream', 'Guacamole (topping/side)', 'Queso Blanco (entreé)'),
			optional('Romaine Lettuce (tacos)'),
		],
	};
}

// Sold burgers, checked 2026-12-28: https://www.fiveguys.com/menu/burgers/ lists Hamburger, Cheeseburger,
// Bacon Burger and Bacon Cheeseburger (two patties) and a one-patty Little version of each. Cheese is one
// slice per patty, which matches the page's calories. https://www.fiveguys.com/nutritional-allergy-information/
// says every burger is also sold without a bun, in a wrap or bowl.
// The guide lists two cheese and bacon suppliers. Cheese supplier K is read as the Kraft cheese that the
// nutrition page names (our inference). It has 4 g protein per slice to supplier S's 3 g, and no carb figure.
// The bacon is supplier S, the lower of the two protein figures.
export function fiveGuysBurgers(item: Lookup): Item[] {
	const bun = item('Hamburger Bun');
	const patty = item('Hamburger Patty');
	const cheese = item('Cheese (1 slice) (Supplier K)');
	const bacon = item('Bacon (2 pieces) (Supplier S)');

	const burger = (little: boolean, cheesy: boolean, withBacon: boolean, bunless: boolean): Item => {
		const patties = little ? 1 : 2;
		const parts: Part[] = bunless ? [[patty, patties]] : [[bun, 1], [patty, patties]];

		if (cheesy) parts.push([cheese, patties]);

		if (withBacon) parts.push([bacon, 1]);
		const kind = `${withBacon ? 'Bacon ' : ''}${cheesy ? 'Cheeseburger' : withBacon ? 'Burger' : 'Hamburger'}`;
		const name = `${little ? 'Little ' : ''}${kind}`;
		const serving = parts.map(([part, count]) => `${count} × ${part[0]}`).join(', ');
		const { calories, protein, carbs, fat } = totals(parts);

		// Grouped by burger, so the bunless one counts against the same two-order cap.
		return [bunless ? `${name} (no bun)` : name, serving, calories, protein, carbs, fat, name];
	};

	const choices = [false, true];

	return choices.flatMap((little) => choices.flatMap((cheesy) => choices.flatMap((withBacon) => (
		choices.map((bunless) => burger(little, cheesy, withBacon, bunless))
	))));
}
