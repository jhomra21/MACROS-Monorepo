const connectors = new Set(['a', 'an', 'and', 'as', 'at', 'by', 'for', 'in', 'of', 'on', 'or', 'the', 'to', 'with'])

export function foodDisplayText(value: string): string {
  return displayCase(value.trim().replace(/\s+/g, ' '), false)
}

export function foodDisplayBrand(value: string | undefined): string | undefined {
  if (value == null) return undefined

  const cleanValue = value.trim().replace(/(?:,\s*|\s+)(?:inc\.?|llc|corp\.?|corporation|co\.?|company|limited|ltd\.?)$/i, '')
  const seen = new Set<string>()
  const brands: string[] = []

  for (const part of cleanValue.split(',')) {
    const brand = part.trim().replace(/^[a-z]{2,3}:\s*/, '').replace(/\s+/g, ' ')
      .trim()

    if (!brand || seen.has(brand.toLowerCase())) continue

    seen.add(brand.toLowerCase())

    brands.push(displayCaseBrand(brand))
  }

  return brands.join(', ') || undefined
}

const canonicalBrands = new Map([
  ["mcdonald's", "McDonald's"],
  ["domino's", "Domino's"],
  ["dunkin'", "Dunkin'"],
  ["raising cane's", "Raising Cane's"],
  ['chick-fil-a', 'Chick-fil-A'],
  ['burger king', 'Burger King'],
  ['five guys', 'Five Guys'],
  ['panda express', 'Panda Express'],
  ['taco bell', 'Taco Bell'],
  ['panera bread', 'Panera Bread'],
  ['starbucks', 'Starbucks'],
  ['chipotle', 'Chipotle'],
  ['popeyes', 'Popeyes'],
])

function displayCaseBrand(value: string): string {
  const canonical = canonicalBrands.get(value.toLowerCase())

  if (canonical != null) return canonical

  if (/\p{Lu}/u.test(value)) return value

  return value.split(' ').map((token) => token.split('-').map(capitalizeFirstLetter).join('-')).join(' ')
}

function capitalizeFirstLetter(value: string): string {
  const firstLetter = value.match(/\p{L}/u)?.[0]

  if (firstLetter == null) return value

  const index = value.indexOf(firstLetter)

  return `${value.slice(0, index)}${firstLetter.toUpperCase()}${value.slice(index + firstLetter.length)}`
}

function displayCase(value: string, isBrand: boolean): string {
  if (/\p{Ll}/u.test(value)) return value

  return value.split(' ').map((token, index) => {
    if (/\d/.test(token)) return token

    // Explicit country initialism and ampersand-separated initials only:
    // length alone would incorrectly preserve ordinary words such as THE or COW.
    if (isBrand && (token === 'USA' || /^[A-Z]&[A-Z]$/.test(token))) return token
    const lower = token.toLowerCase()

    if (index > 0 && connectors.has(lower)) return lower

    return lower.replace(/\p{L}[\p{L}'’]*/gu, (word) =>
      word.charAt(0).toUpperCase() + word.slice(1))
  }).join(' ')
}
