# Cats

The source of truth is `Packages/MeowtownCore/Sources/MeowtownCore/Cats.swift`. `ConsistencyTests` checks it against the rest of the game. This page is the readable copy for review.

The Collection's total is worked out from the catalogue: 9 rare cats, 1 regional cat and 15 neighbourhood cats, 25 in every region. Your own cat and friends' cats are shown but not counted. Community and adoptable cats (Kopi, Luna) arrive in Phase 3, named by the partner in each region.

## Looks

Every cat is a coat plus features (`CatLook`), drawn by `CatArt` from the sitting sprite. Rare and regional cats have two or more features; `ConsistencyTests` checks no two cats share a look and every pair differs by at least 12 pixels. Pudding and Sunday are chonky (Alvin, 2026-12-05). Reference sheet: meowtown-cats-v4.

## Rare cats (9), each with a keepsake

| Cat | Coat | How you meet her | Keepsake |
|---|---|---|---|
| Biscuit | Tuxedo | Follows your cat home on your first goal day | Biscuit's bandana (outfit) |
| Toast | Ginger | A walk of 1,000 steps before 9am | Sun hat (outfit) |
| Noodle | Tabby | A big day: one and a half times your goal | Noodle bowl (decoration) |
| Sunday | Cream | Reach your goal on a weekend | Picnic blanket (decoration) |
| Koi | Orange and white | Lives by the pond; met when you uncover it | Fish cushion (decoration) |
| Bamboo | Black | Lives in the bamboo grove | Bamboo plant (decoration) |
| Pebble | Grey | Lives on the hills | Smooth stone (shelf) |
| Jasmine | Tortoiseshell | Lives in the community garden | Flower crown (outfit) |
| Duchess | White | Drops in on a cat party; everyone there meets her | Tiara (outfit) |

Walk-based rare cats are a chance on each qualifying walk and certain by the third. Biscuit always comes on your first goal day, since that day only happens once. Tapping a cat you haven't met shows exactly how to meet her. Landmark cats are certain when you uncover the place.

## Regional cat (1 per player)

From the phone's region setting, no location. Everyone gets exactly one, so totals match everywhere. She comes looking for you once you've reached your goal on 7 days (by chance on each goal day after that, certain by the third).

| Region | Cat | Keepsake |
|---|---|---|
| Singapore | Kaya, a Singapura | Kopi cup |
| Everywhere else | Atlas, a well-travelled silver tabby | Travel bag |

More regions can get their own cat later without changing anyone's total.

## Neighbourhood cats (15)

Met now and then on any walk of 2,000 steps or more, once you're exploring their neighbourhood; one comes for certain by the fourth such day. No keepsake. Names work anywhere in the world.

| Home meadow | Riverside market | Hilltop lanes |
|---|---|---|
| Mango (ginger) | Hazel (brown) | Cloud (white) |
| Pudding (cream) | Nori (grey) | Smudge (tuxedo) |
| Ash (silver tabby) | Toffee (tortoiseshell) | Fig (black) |
| Bean (black) | Waffle (cream) | Maple (orange and white) |
| Lulu (calico) | Olive (brown) | Pip (tabby) |

## Rules the tests hold

- Nothing rewards rain, bad weather or late-night walks; hints say what to do, never weather or time of night.
- Every cat can be met; every landmark has exactly one cat; every neighbourhood can be reached.
- Each keepsake belongs to one cat and isn't earned any other way.
- The count shown is collectible cats met, never more than the total.
