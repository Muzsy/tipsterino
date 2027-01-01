-- Curated team choices for finals questions. Arrays share a team order across languages.
create table football_quiz.team_editions (
  category text not null,
  edition integer not null check (edition between 1000 and 9999),
  en jsonb not null check (jsonb_array_length(en) = 4),
  hu jsonb not null check (jsonb_array_length(hu) = 4),
  primary key (category, edition)
);

create table football_quiz.question_team_editions (
  question text primary key references football_quiz.questions(id) on delete cascade,
  category text not null,
  edition integer not null,
  foreign key (category, edition) references football_quiz.team_editions(category, edition)
);
alter table football_quiz.team_editions enable row level security;
alter table football_quiz.question_team_editions enable row level security;

-- Sources for the final four: FIFA World Cup results, UEFA EURO and the European Cups Archive.
insert into football_quiz.team_editions (category, edition, en, hu) values
  ('world_cup', 1930, '["Uruguay","Argentina","United States","Yugoslavia"]'::jsonb, '["Uruguay","Argentína","Egyesült Államok","Jugoszlávia"]'::jsonb),
  ('world_cup', 1934, '["Italy","Czechoslovakia","Germany","Austria"]'::jsonb, '["Olaszország","Csehszlovákia","Németország","Ausztria"]'::jsonb),
  ('world_cup', 1938, '["Italy","Hungary","Brazil","Sweden"]'::jsonb, '["Olaszország","Magyarország","Brazília","Svédország"]'::jsonb),
  ('world_cup', 1954, '["West Germany","Hungary","Austria","Uruguay"]'::jsonb, '["NSZK","Magyarország","Ausztria","Uruguay"]'::jsonb),
  ('world_cup', 1958, '["Brazil","Sweden","France","West Germany"]'::jsonb, '["Brazília","Svédország","Franciaország","NSZK"]'::jsonb),
  ('world_cup', 1962, '["Brazil","Czechoslovakia","Chile","Yugoslavia"]'::jsonb, '["Brazília","Csehszlovákia","Chile","Jugoszlávia"]'::jsonb),
  ('world_cup', 1966, '["England","West Germany","Portugal","Soviet Union"]'::jsonb, '["Anglia","NSZK","Portugália","Szovjetunió"]'::jsonb),
  ('world_cup', 1970, '["Brazil","Italy","West Germany","Uruguay"]'::jsonb, '["Brazília","Olaszország","NSZK","Uruguay"]'::jsonb),
  ('world_cup', 1974, '["West Germany","Netherlands","Poland","Brazil"]'::jsonb, '["NSZK","Hollandia","Lengyelország","Brazília"]'::jsonb),
  ('world_cup', 1978, '["Argentina","Netherlands","Brazil","Italy"]'::jsonb, '["Argentína","Hollandia","Brazília","Olaszország"]'::jsonb),
  ('world_cup', 1982, '["Italy","West Germany","Poland","France"]'::jsonb, '["Olaszország","NSZK","Lengyelország","Franciaország"]'::jsonb),
  ('world_cup', 1986, '["Argentina","West Germany","France","Belgium"]'::jsonb, '["Argentína","NSZK","Franciaország","Belgium"]'::jsonb),
  ('world_cup', 1990, '["West Germany","Argentina","Italy","England"]'::jsonb, '["NSZK","Argentína","Olaszország","Anglia"]'::jsonb),
  ('world_cup', 1994, '["Brazil","Italy","Sweden","Bulgaria"]'::jsonb, '["Brazília","Olaszország","Svédország","Bulgária"]'::jsonb),
  ('world_cup', 1998, '["France","Brazil","Croatia","Netherlands"]'::jsonb, '["Franciaország","Brazília","Horvátország","Hollandia"]'::jsonb),
  ('world_cup', 2002, '["Brazil","Germany","Turkey","South Korea"]'::jsonb, '["Brazília","Németország","Törökország","Dél-Korea"]'::jsonb),
  ('world_cup', 2006, '["Italy","France","Germany","Portugal"]'::jsonb, '["Olaszország","Franciaország","Németország","Portugália"]'::jsonb),
  ('world_cup', 2010, '["Spain","Netherlands","Germany","Uruguay"]'::jsonb, '["Spanyolország","Hollandia","Németország","Uruguay"]'::jsonb),
  ('world_cup', 2014, '["Germany","Argentina","Netherlands","Brazil"]'::jsonb, '["Németország","Argentína","Hollandia","Brazília"]'::jsonb),
  ('world_cup', 2018, '["France","Croatia","Belgium","England"]'::jsonb, '["Franciaország","Horvátország","Belgium","Anglia"]'::jsonb),
  ('world_cup', 2022, '["Argentina","France","Croatia","Morocco"]'::jsonb, '["Argentína","Franciaország","Horvátország","Marokkó"]'::jsonb),
  ('euro', 1960, '["Soviet Union","Yugoslavia","Czechoslovakia","France"]'::jsonb, '["Szovjetunió","Jugoszlávia","Csehszlovákia","Franciaország"]'::jsonb),
  ('euro', 1964, '["Spain","Soviet Union","Hungary","Denmark"]'::jsonb, '["Spanyolország","Szovjetunió","Magyarország","Dánia"]'::jsonb),
  ('euro', 1968, '["Italy","Yugoslavia","England","Soviet Union"]'::jsonb, '["Olaszország","Jugoszlávia","Anglia","Szovjetunió"]'::jsonb),
  ('euro', 1972, '["West Germany","Soviet Union","Belgium","Hungary"]'::jsonb, '["NSZK","Szovjetunió","Belgium","Magyarország"]'::jsonb),
  ('euro', 1976, '["Czechoslovakia","West Germany","Netherlands","Yugoslavia"]'::jsonb, '["Csehszlovákia","NSZK","Hollandia","Jugoszlávia"]'::jsonb),
  ('euro', 1980, '["West Germany","Belgium","Czechoslovakia","Italy"]'::jsonb, '["NSZK","Belgium","Csehszlovákia","Olaszország"]'::jsonb),
  ('euro', 1984, '["France","Spain","Denmark","Portugal"]'::jsonb, '["Franciaország","Spanyolország","Dánia","Portugália"]'::jsonb),
  ('euro', 1988, '["Netherlands","Soviet Union","Italy","West Germany"]'::jsonb, '["Hollandia","Szovjetunió","Olaszország","NSZK"]'::jsonb),
  ('euro', 1992, '["Denmark","Germany","Netherlands","Sweden"]'::jsonb, '["Dánia","Németország","Hollandia","Svédország"]'::jsonb),
  ('euro', 1996, '["Germany","Czechia","England","France"]'::jsonb, '["Németország","Csehország","Anglia","Franciaország"]'::jsonb),
  ('euro', 2000, '["France","Italy","Netherlands","Portugal"]'::jsonb, '["Franciaország","Olaszország","Hollandia","Portugália"]'::jsonb),
  ('euro', 2004, '["Greece","Portugal","Czechia","Netherlands"]'::jsonb, '["Görögország","Portugália","Csehország","Hollandia"]'::jsonb),
  ('euro', 2008, '["Spain","Germany","Russia","Turkey"]'::jsonb, '["Spanyolország","Németország","Oroszország","Törökország"]'::jsonb),
  ('euro', 2012, '["Spain","Italy","Germany","Portugal"]'::jsonb, '["Spanyolország","Olaszország","Németország","Portugália"]'::jsonb),
  ('euro', 2016, '["Portugal","France","Germany","Wales"]'::jsonb, '["Portugália","Franciaország","Németország","Wales"]'::jsonb),
  ('euro', 2020, '["Italy","England","Spain","Denmark"]'::jsonb, '["Olaszország","Anglia","Spanyolország","Dánia"]'::jsonb),
  ('euro', 2024, '["Spain","England","France","Netherlands"]'::jsonb, '["Spanyolország","Anglia","Franciaország","Hollandia"]'::jsonb),
  ('champions_league', 1993, '["Marseille","AC Milan","Rangers","IFK Göteborg"]'::jsonb, '["Marseille","AC Milan","Rangers","IFK Göteborg"]'::jsonb),
  ('champions_league', 1994, '["AC Milan","Barcelona","Monaco","Porto"]'::jsonb, '["AC Milan","Barcelona","Monaco","Porto"]'::jsonb),
  ('champions_league', 1995, '["Ajax","AC Milan","Bayern München","Paris Saint-Germain"]'::jsonb, '["Ajax","AC Milan","Bayern München","Paris Saint-Germain"]'::jsonb),
  ('champions_league', 1996, '["Juventus","Ajax","Nantes","Panathinaikos"]'::jsonb, '["Juventus","Ajax","Nantes","Panathinaikos"]'::jsonb),
  ('champions_league', 1997, '["Borussia Dortmund","Juventus","Manchester United","Ajax"]'::jsonb, '["Borussia Dortmund","Juventus","Manchester United","Ajax"]'::jsonb),
  ('champions_league', 1998, '["Real Madrid","Juventus","Borussia Dortmund","Monaco"]'::jsonb, '["Real Madrid","Juventus","Borussia Dortmund","Monaco"]'::jsonb),
  ('champions_league', 1999, '["Manchester United","Bayern München","Juventus","Dynamo Kyiv"]'::jsonb, '["Manchester United","Bayern München","Juventus","Dynamo Kyiv"]'::jsonb),
  ('champions_league', 2000, '["Real Madrid","Valencia","Bayern München","Barcelona"]'::jsonb, '["Real Madrid","Valencia","Bayern München","Barcelona"]'::jsonb),
  ('champions_league', 2001, '["Bayern München","Valencia","Real Madrid","Leeds United"]'::jsonb, '["Bayern München","Valencia","Real Madrid","Leeds United"]'::jsonb),
  ('champions_league', 2002, '["Real Madrid","Bayer Leverkusen","Barcelona","Manchester United"]'::jsonb, '["Real Madrid","Bayer Leverkusen","Barcelona","Manchester United"]'::jsonb),
  ('champions_league', 2003, '["AC Milan","Juventus","Inter","Real Madrid"]'::jsonb, '["AC Milan","Juventus","Inter","Real Madrid"]'::jsonb),
  ('champions_league', 2004, '["Porto","Monaco","Deportivo La Coruña","Chelsea"]'::jsonb, '["Porto","Monaco","Deportivo La Coruña","Chelsea"]'::jsonb),
  ('champions_league', 2005, '["Liverpool","AC Milan","Chelsea","PSV Eindhoven"]'::jsonb, '["Liverpool","AC Milan","Chelsea","PSV Eindhoven"]'::jsonb),
  ('champions_league', 2006, '["Barcelona","Arsenal","AC Milan","Villarreal"]'::jsonb, '["Barcelona","Arsenal","AC Milan","Villarreal"]'::jsonb),
  ('champions_league', 2008, '["Manchester United","Chelsea","Barcelona","Liverpool"]'::jsonb, '["Manchester United","Chelsea","Barcelona","Liverpool"]'::jsonb),
  ('champions_league', 2010, '["Inter","Bayern München","Barcelona","Lyon"]'::jsonb, '["Inter","Bayern München","Barcelona","Lyon"]'::jsonb),
  ('champions_league', 2014, '["Real Madrid","Atlético Madrid","Bayern München","Chelsea"]'::jsonb, '["Real Madrid","Atlético Madrid","Bayern München","Chelsea"]'::jsonb),
  ('champions_league', 2019, '["Liverpool","Tottenham","Barcelona","Ajax"]'::jsonb, '["Liverpool","Tottenham","Barcelona","Ajax"]'::jsonb),
  ('champions_league', 2020, '["Bayern München","Paris Saint-Germain","Lyon","RB Leipzig"]'::jsonb, '["Bayern München","Paris Saint-Germain","Lyon","RB Leipzig"]'::jsonb),
  ('champions_league', 2023, '["Manchester City","Inter","Real Madrid","AC Milan"]'::jsonb, '["Manchester City","Inter","Real Madrid","AC Milan"]'::jsonb);

-- Only revise unchanged starter prompts and choices. Preserve any editor's explanation,
-- publication state and other metadata. Already issued rounds keep their snapshot.
with starter(id, category, edition, correct, old_en, old_hu) as (
  values
    ('world_cup-1930', 'world_cup', 1930, 0, '{"prompt":"Who won the 1930 men’s World Cup?","options":["Uruguay","Netherlands","Sweden","Greece"]}'::jsonb, '{"prompt":"Ki nyerte az 1930-as férfi-vb döntőjét?","options":["Uruguay","Hollandia","Svédország","Görögország"]}'::jsonb),
    ('world_cup-1934', 'world_cup', 1934, 1, '{"prompt":"Which team lost to Italy in the 1934 men’s World Cup final?","options":["Czechoslovakia","England","Soviet Union","Sweden"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen az 1934-es férfi-vb döntője után?","options":["Csehszlovákia","Anglia","Szovjetunió","Svédország"]}'::jsonb),
    ('world_cup-1954', 'world_cup', 1954, 0, '{"prompt":"Who lifted the trophy after facing Hungary in the 1954 men’s World Cup final?","options":["West Germany","Czechia","Spain","Croatia"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát az 1954-es férfi-vb döntője után?","options":["NSZK","Csehország","Spanyolország","Horvátország"]}'::jsonb),
    ('world_cup-1958', 'world_cup', 1958, 0, '{"prompt":"Who won the 1958 men’s World Cup?","options":["Brazil","Belgium","Argentina","Hungary"]}'::jsonb, '{"prompt":"Ki nyerte az 1958-as férfi-vb döntőjét?","options":["Brazília","Belgium","Argentína","Magyarország"]}'::jsonb),
    ('world_cup-1962', 'world_cup', 1962, 1, '{"prompt":"Which team lost to Brazil in the 1962 men’s World Cup final?","options":["Czechoslovakia","Croatia","Yugoslavia","Italy"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen az 1962-es férfi-vb döntője után?","options":["Csehszlovákia","Horvátország","Jugoszlávia","Olaszország"]}'::jsonb),
    ('world_cup-1970', 'world_cup', 1970, 0, '{"prompt":"Who lifted the trophy after facing Italy in the 1970 men’s World Cup final?","options":["Brazil","Yugoslavia","Portugal","Uruguay"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát az 1970-es férfi-vb döntője után?","options":["Brazília","Jugoszlávia","Portugália","Uruguay"]}'::jsonb),
    ('world_cup-1974', 'world_cup', 1974, 0, '{"prompt":"Who won the 1974 men’s World Cup?","options":["West Germany","Brazil","Yugoslavia","Portugal"]}'::jsonb, '{"prompt":"Ki nyerte az 1974-es férfi-vb döntőjét?","options":["NSZK","Brazília","Jugoszlávia","Portugália"]}'::jsonb),
    ('world_cup-1978', 'world_cup', 1978, 1, '{"prompt":"Which team lost to Argentina in the 1978 men’s World Cup final?","options":["Netherlands","Portugal","West Germany","Denmark"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen az 1978-as férfi-vb döntője után?","options":["Hollandia","Portugália","NSZK","Dánia"]}'::jsonb),
    ('world_cup-1986', 'world_cup', 1986, 0, '{"prompt":"Who lifted the trophy after facing West Germany in the 1986 men’s World Cup final?","options":["Argentina","Soviet Union","Netherlands","Sweden"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát az 1986-os férfi-vb döntője után?","options":["Argentína","Szovjetunió","Hollandia","Svédország"]}'::jsonb),
    ('world_cup-1990', 'world_cup', 1990, 0, '{"prompt":"Who won the 1990 men’s World Cup?","options":["West Germany","Spain","Hungary","Czechoslovakia"]}'::jsonb, '{"prompt":"Ki nyerte az 1990-es férfi-vb döntőjét?","options":["NSZK","Spanyolország","Magyarország","Csehszlovákia"]}'::jsonb),
    ('world_cup-1994', 'world_cup', 1994, 1, '{"prompt":"Which team lost to Brazil in the 1994 men’s World Cup final?","options":["Italy","Uruguay","Argentina","England"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen az 1994-es férfi-vb döntője után?","options":["Olaszország","Uruguay","Argentína","Anglia"]}'::jsonb),
    ('world_cup-2002', 'world_cup', 2002, 0, '{"prompt":"Who lifted the trophy after facing Germany in the 2002 men’s World Cup final?","options":["Brazil","Netherlands","Spain","France"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát a 2002-es férfi-vb döntője után?","options":["Brazília","Hollandia","Spanyolország","Franciaország"]}'::jsonb),
    ('world_cup-2006', 'world_cup', 2006, 0, '{"prompt":"Who won the 2006 men’s World Cup?","options":["Italy","Soviet Union","Greece","Spain"]}'::jsonb, '{"prompt":"Ki nyerte a 2006-os férfi-vb döntőjét?","options":["Olaszország","Szovjetunió","Görögország","Spanyolország"]}'::jsonb),
    ('world_cup-2010', 'world_cup', 2010, 1, '{"prompt":"Which team lost to Spain in the 2010 men’s World Cup final?","options":["Netherlands","Sweden","Hungary","Croatia"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen a 2010-es férfi-vb döntője után?","options":["Hollandia","Svédország","Magyarország","Horvátország"]}'::jsonb),
    ('world_cup-2018', 'world_cup', 2018, 0, '{"prompt":"Who lifted the trophy after facing Croatia in the 2018 men’s World Cup final?","options":["France","Greece","Argentina","Belgium"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát a 2018-as férfi-vb döntője után?","options":["Franciaország","Görögország","Argentína","Belgium"]}'::jsonb),
    ('world_cup-2022', 'world_cup', 2022, 0, '{"prompt":"Who won the 2022 men’s World Cup?","options":["Argentina","Spain","Uruguay","Netherlands"]}'::jsonb, '{"prompt":"Ki nyerte a 2022-es férfi-vb döntőjét?","options":["Argentína","Spanyolország","Uruguay","Hollandia"]}'::jsonb),
    ('euro-1960', 'euro', 1960, 0, '{"prompt":"Who won the 1960 men’s EURO?","options":["Soviet Union","Belgium","Argentina","Croatia"]}'::jsonb, '{"prompt":"Ki nyerte az 1960-as férfi-Eb döntőjét?","options":["Szovjetunió","Belgium","Argentína","Horvátország"]}'::jsonb),
    ('euro-1964', 'euro', 1964, 1, '{"prompt":"Which team lost to Spain in the 1964 men’s EURO final?","options":["Soviet Union","West Germany","Argentina","Belgium"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen az 1964-es férfi-Eb döntője után?","options":["Szovjetunió","NSZK","Argentína","Belgium"]}'::jsonb),
    ('euro-1972', 'euro', 1972, 0, '{"prompt":"Who lifted the trophy after facing Soviet Union in the 1972 men’s EURO final?","options":["West Germany","Germany","Czechia","Croatia"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát az 1972-es férfi-Eb döntője után?","options":["NSZK","Németország","Csehország","Horvátország"]}'::jsonb),
    ('euro-1976', 'euro', 1976, 0, '{"prompt":"Who won the 1976 men’s EURO?","options":["Czechoslovakia","Uruguay","Hungary","France"]}'::jsonb, '{"prompt":"Ki nyerte az 1976-os férfi-Eb döntőjét?","options":["Csehszlovákia","Uruguay","Magyarország","Franciaország"]}'::jsonb),
    ('euro-1980', 'euro', 1980, 1, '{"prompt":"Which team lost to West Germany in the 1980 men’s EURO final?","options":["Belgium","Sweden","Croatia","Germany"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen az 1980-as férfi-Eb döntője után?","options":["Belgium","Svédország","Horvátország","Németország"]}'::jsonb),
    ('euro-1988', 'euro', 1988, 0, '{"prompt":"Who lifted the trophy after facing Soviet Union in the 1988 men’s EURO final?","options":["Netherlands","France","Uruguay","Brazil"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát az 1988-as férfi-Eb döntője után?","options":["Hollandia","Franciaország","Uruguay","Brazília"]}'::jsonb),
    ('euro-1992', 'euro', 1992, 0, '{"prompt":"Who won the 1992 men’s EURO?","options":["Denmark","England","Yugoslavia","Sweden"]}'::jsonb, '{"prompt":"Ki nyerte az 1992-es férfi-Eb döntőjét?","options":["Dánia","Anglia","Jugoszlávia","Svédország"]}'::jsonb),
    ('euro-1996', 'euro', 1996, 1, '{"prompt":"Which team lost to Germany in the 1996 men’s EURO final?","options":["Czechia","Yugoslavia","Italy","Denmark"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen az 1996-os férfi-Eb döntője után?","options":["Csehország","Jugoszlávia","Olaszország","Dánia"]}'::jsonb),
    ('euro-2004', 'euro', 2004, 0, '{"prompt":"Who lifted the trophy after facing Portugal in the 2004 men’s EURO final?","options":["Greece","Argentina","Netherlands","Soviet Union"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát a 2004-es férfi-Eb döntője után?","options":["Görögország","Argentína","Hollandia","Szovjetunió"]}'::jsonb),
    ('euro-2008', 'euro', 2008, 0, '{"prompt":"Who won the 2008 men’s EURO?","options":["Spain","France","Sweden","Czechia"]}'::jsonb, '{"prompt":"Ki nyerte a 2008-as férfi-Eb döntőjét?","options":["Spanyolország","Franciaország","Svédország","Csehország"]}'::jsonb),
    ('euro-2012', 'euro', 2012, 1, '{"prompt":"Which team lost to Spain in the 2012 men’s EURO final?","options":["Italy","France","England","Hungary"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen a 2012-es férfi-Eb döntője után?","options":["Olaszország","Franciaország","Anglia","Magyarország"]}'::jsonb),
    ('euro-2020', 'euro', 2020, 0, '{"prompt":"Who lifted the trophy after facing England in the 2020 men’s EURO final?","options":["Italy","Czechoslovakia","Hungary","Croatia"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát a 2020-as férfi-Eb döntője után?","options":["Olaszország","Csehszlovákia","Magyarország","Horvátország"]}'::jsonb),
    ('euro-2024', 'euro', 2024, 0, '{"prompt":"Who won the 2024 men’s EURO?","options":["Spain","Denmark","Czechia","Soviet Union"]}'::jsonb, '{"prompt":"Ki nyerte a 2024-es férfi-Eb döntőjét?","options":["Spanyolország","Dánia","Csehország","Szovjetunió"]}'::jsonb),
    ('champions_league-1993', 'champions_league', 1993, 0, '{"prompt":"Who won the 1993 Champions League?","options":["Marseille","Bayer Leverkusen","Barcelona","Liverpool"]}'::jsonb, '{"prompt":"Ki nyerte az 1993-as Bajnokok Ligája döntőjét?","options":["Marseille","Bayer Leverkusen","Barcelona","Liverpool"]}'::jsonb),
    ('champions_league-1994', 'champions_league', 1994, 1, '{"prompt":"Which team lost to AC Milan in the 1994 Champions League final?","options":["Barcelona","Liverpool","Inter","Bayer Leverkusen"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen az 1994-es Bajnokok Ligája döntője után?","options":["Barcelona","Liverpool","Inter","Bayer Leverkusen"]}'::jsonb),
    ('champions_league-1996', 'champions_league', 1996, 0, '{"prompt":"Who lifted the trophy after facing Ajax in the 1996 Champions League final?","options":["Juventus","Bayern München","Arsenal","AC Milan"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát az 1996-os Bajnokok Ligája döntője után?","options":["Juventus","Bayern München","Arsenal","AC Milan"]}'::jsonb),
    ('champions_league-1997', 'champions_league', 1997, 0, '{"prompt":"Who won the 1997 Champions League?","options":["Borussia Dortmund","Chelsea","Real Madrid","AC Milan"]}'::jsonb, '{"prompt":"Ki nyerte az 1997-es Bajnokok Ligája döntőjét?","options":["Borussia Dortmund","Chelsea","Real Madrid","AC Milan"]}'::jsonb),
    ('champions_league-1998', 'champions_league', 1998, 1, '{"prompt":"Which team lost to Real Madrid in the 1998 Champions League final?","options":["Juventus","Bayern München","Manchester United","Chelsea"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen az 1998-as Bajnokok Ligája döntője után?","options":["Juventus","Bayern München","Manchester United","Chelsea"]}'::jsonb),
    ('champions_league-2000', 'champions_league', 2000, 0, '{"prompt":"Who lifted the trophy after facing Valencia in the 2000 Champions League final?","options":["Real Madrid","Tottenham","Marseille","Manchester United"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát a 2000-es Bajnokok Ligája döntője után?","options":["Real Madrid","Tottenham","Marseille","Manchester United"]}'::jsonb),
    ('champions_league-2001', 'champions_league', 2001, 0, '{"prompt":"Who won the 2001 Champions League?","options":["Bayern München","Atlético Madrid","Bayer Leverkusen","Juventus"]}'::jsonb, '{"prompt":"Ki nyerte a 2001-es Bajnokok Ligája döntőjét?","options":["Bayern München","Atlético Madrid","Bayer Leverkusen","Juventus"]}'::jsonb),
    ('champions_league-2002', 'champions_league', 2002, 1, '{"prompt":"Which team lost to Real Madrid in the 2002 Champions League final?","options":["Bayer Leverkusen","Bayern München","Manchester United","Liverpool"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen a 2002-es Bajnokok Ligája döntője után?","options":["Bayer Leverkusen","Bayern München","Manchester United","Liverpool"]}'::jsonb),
    ('champions_league-2004', 'champions_league', 2004, 0, '{"prompt":"Who lifted the trophy after facing Monaco in the 2004 Champions League final?","options":["Porto","Paris Saint-Germain","Juventus","Arsenal"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát a 2004-es Bajnokok Ligája döntője után?","options":["Porto","Paris Saint-Germain","Juventus","Arsenal"]}'::jsonb),
    ('champions_league-2005', 'champions_league', 2005, 0, '{"prompt":"Who won the 2005 Champions League?","options":["Liverpool","Bayer Leverkusen","Bayern München","Atlético Madrid"]}'::jsonb, '{"prompt":"Ki nyerte a 2005-ös Bajnokok Ligája döntőjét?","options":["Liverpool","Bayer Leverkusen","Bayern München","Atlético Madrid"]}'::jsonb),
    ('champions_league-2006', 'champions_league', 2006, 1, '{"prompt":"Which team lost to Barcelona in the 2006 Champions League final?","options":["Arsenal","Valencia","Manchester United","Tottenham"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen a 2006-os Bajnokok Ligája döntője után?","options":["Arsenal","Valencia","Manchester United","Tottenham"]}'::jsonb),
    ('champions_league-2010', 'champions_league', 2010, 0, '{"prompt":"Who lifted the trophy after facing Bayern München in the 2010 Champions League final?","options":["Inter","AC Milan","Marseille","Monaco"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát a 2010-es Bajnokok Ligája döntője után?","options":["Inter","AC Milan","Marseille","Monaco"]}'::jsonb),
    ('champions_league-2014', 'champions_league', 2014, 0, '{"prompt":"Who won the 2014 Champions League?","options":["Real Madrid","Inter","Ajax","Arsenal"]}'::jsonb, '{"prompt":"Ki nyerte a 2014-es Bajnokok Ligája döntőjét?","options":["Real Madrid","Inter","Ajax","Arsenal"]}'::jsonb),
    ('champions_league-2019', 'champions_league', 2019, 1, '{"prompt":"Which team lost to Liverpool in the 2019 Champions League final?","options":["Tottenham","Bayern München","AC Milan","Inter"]}'::jsonb, '{"prompt":"Melyik csapat végzett a második helyen a 2019-es Bajnokok Ligája döntője után?","options":["Tottenham","Bayern München","AC Milan","Inter"]}'::jsonb),
    ('champions_league-2023', 'champions_league', 2023, 0, '{"prompt":"Who lifted the trophy after facing Inter in the 2023 Champions League final?","options":["Manchester City","Porto","Valencia","AC Milan"]}'::jsonb, '{"prompt":"Melyik csapat emelhette fel a trófeát a 2023-as Bajnokok Ligája döntője után?","options":["Manchester City","Porto","Valencia","AC Milan"]}'::jsonb)
), revised as (
  update football_quiz.questions q
     set correct = s.correct,
         translations = jsonb_set(
           jsonb_set(q.translations, '{en,options}', e.en), '{hu,options}', e.hu
         )
    from starter s
    join football_quiz.team_editions e on e.category = s.category and e.edition = s.edition
   where q.id = s.id and q.category = s.category and q.correct = 0
     and (q.translations->'en') - 'explanation' = s.old_en
     and (q.translations->'hu') - 'explanation' = s.old_hu
  returning q.id, s.category, s.edition
)
insert into football_quiz.question_team_editions (question, category, edition)
select id, category, edition from revised;

create or replace function public.admin_import_football_quiz(p_questions jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  item jsonb;
  row_number bigint;
  imported integer;
  team_edition integer;
  registered_category text;
  roster football_quiz.team_editions;
begin
  perform public.require_staff(true);
  -- Reuse the normal file and translation validation. An edition error below
  -- raises in the same transaction, undoing the whole import.
  imported := football_quiz.import_questions(p_questions);

  for item, row_number in
    select value, ordinality from jsonb_array_elements(p_questions) with ordinality
  loop
    select category, edition into registered_category, team_edition
      from football_quiz.question_team_editions
     where question = item->>'id';
    if item ? 'team_edition' then
      if jsonb_typeof(item->'team_edition') is distinct from 'number'
        or coalesce(item->>'team_edition', '') !~ '^[1-9][0-9]{3}$' then
        raise exception 'quiz_invalid_question' using errcode = '22023', detail = row_number::text;
      end if;
      team_edition := (item->>'team_edition')::integer;
    elsif team_edition is null then
      continue;
    elsif registered_category <> item->>'category' then
      raise exception 'quiz_invalid_question' using errcode = '22023', detail = row_number::text;
    end if;

    select * into roster from football_quiz.team_editions
     where category = item->>'category' and edition = team_edition;
    if not found or exists (
      select from generate_series(0, 3) as choice(slot)
       where not exists (
         select from generate_series(0, 3) as finalist(slot)
          where lower(btrim(item->'translations'->'en'->'options'->>choice.slot)) =
                lower(btrim(roster.en->>finalist.slot))
            and lower(btrim(item->'translations'->'hu'->'options'->>choice.slot)) =
                lower(btrim(roster.hu->>finalist.slot))
       )
    ) then
      raise exception 'quiz_invalid_question' using errcode = '22023', detail = row_number::text;
    end if;

    insert into football_quiz.question_team_editions (question, category, edition)
      values (item->>'id', item->>'category', team_edition)
      on conflict (question) do update set category = excluded.category, edition = excluded.edition;
  end loop;

  return imported;
end;
$$;
