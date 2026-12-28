# Game design

Open-world action adventure: driving, exploration, music culture, business and a story about ownership and community.

## Look and feel (from the owner's two reference videos)
| Seen in the videos | In 0.1.0 |
|---|---|
| Warm afternoon sun, big blue sky | Day/night cycle starting at golden hour |
| Tall CBD tower, billboards, shop fronts | Finance House tower, fictional billboards and shops |
| Blue-and-white minibuses, busy roads | Minibus vehicle and traffic, left-hand driving |
| Cairo Road with trees | Cairo Road with jacarandas |
| Dance challenges and street crews | Dance circle and a dance button |
| Round minimap, clock, green cash, star rating | Minimap, clock, kwacha counter (stars wait for police AI) |
| Police chases, gunfights, helicopters | Not built |
| Photo-real detail | Not attempted; stylised low-poly to run on phones |

The videos imitate another company's games. This project keeps the mood but uses its own map, names, UI and assets.

## Core loop
Take a mission, travel, complete objectives, earn money and reputation, improve the garage and car, unlock more.

## Since 0.4.0
Guns, wanted stars and police chases belong to Kondwani, a fictional lead. Mutale, Temba and Lubinda
are fictional crew members and stay unarmed.

## Getting closer to realism
The art limit is assets, not code. Supply or buy `.glb` models you have the rights to (cars, rigged people,
buildings) and they can replace the code-built ones; see `assets/models/README.md`. Photo-real people also need each person's written consent.


## Expanded Lusaka districts and side hustles (0.12.0)

The playable district expands beyond the original central ring into fictionalised, gameplay-scale neighbourhoods inspired by Matero, Northmead, the Industrial Area, Kalingalinga, Kanyama, Chilenje and Kamwala Extension. Distances are deliberately compressed and are not a surveyed map. Outer connector routes carry AI traffic around the new districts.

Side hustles: Market Hustle (carry crates and mealie-meal sacks on foot), Keep the Pitch Safe (protect community vendors from an extortion crew), and Northmead Night Run (deliver sound equipment in a marked blue commuter minibus). Jobs are started by speaking to their named NPCs when no other mission is active. The heavy-load task slows the player and disables sprinting while the load is carried.

The fictional local vehicle roster includes white/blue commuter minibuses, practical pickups, saloons, hatchbacks, a utility SUV, a passenger bus and a commuter motorbike. It uses original in-game names and does not imply manufacturer affiliation. The motorbike uses a separately articulated fallback model when a downloaded mesh does not provide independent wheel nodes, preserving steering and wheel rotation.
