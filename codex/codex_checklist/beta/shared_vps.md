# Checklist – shared_vps

- [x] #1 Két példány fut egymás mellett ütközés nélkül, külön adatbázissal és kulcsokkal.
- [x] #2 Kívülről csak a weboldal és az app által használt API érhető el, a belépési korlát látogatónként számol.
- [x] #3 Egy paranccsal kiadható a `main` egy változata; a hibás migráció nem hagy nyomot, az előző weboldal visszaállítható.
- [x] #4 A mentés titkosított, és egy üres példány teljesen visszaállítható belőle.
- [ ] #5 Mindkét példánynak együttes memória- és processzorkorlátja van.
- [x] verify.sh lefutott
