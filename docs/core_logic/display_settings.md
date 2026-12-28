# Kinézet, nyelv, világos vagy sötét mód

| Beállítás | Hol él | Miért |
|---|---|---|
| Kinézet, nyelv | a fiókon (`profiles.display_look`, `display_locale`), másolat a készüléken | minden készüléken ugyanaz legyen |
| Világos vagy sötét mód | csak a készüléken | telefonon és gépen gyakran más kell |

A készülék másolata (`display_settings.dart`) miatt az app induláskor azonnal a jó kinézettel jelenik meg, és vendégként vagy kapcsolat nélkül is működik. A kettőt az `account_display_provider.dart` tartja egyformán.

- **Betöltés:** belépéskor, induláskor, és amikor az app újra előtérbe kerül. A fiók értéke felülírja a készülékét.
- **Mentés:** választáskor azonnal. Ha nem sikerül, a készülék megjegyzi, és a következő betöltéskor pótolja; addig a fiók régi értéke nem írja felül.
- **Még üres fiók:** a készüléken korábban vagy regisztráció előtt választott érték felkerül a fiókra. Az alapértelmezett nem, hogy egy sosem állított készülék ne előzze meg azt, amelyiken a felhasználó választott.
- **Közös készülék:** kijelentkezés után a kinézet marad, de a következő felhasználó nem örökli: a saját fiókja értékét kapja, vagy az alapértelmezettet.
- **Ismeretlen érték** (újabb app mentette): a készülék a sajátját tartja meg, és a fiókét nem írja felül.
