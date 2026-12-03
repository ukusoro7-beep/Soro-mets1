SORO METS 2.0 – ESIMENE MVP

Failid:
- index.html: veebirakenduse esimene töötav kasutajaliides
- schema.sql: Supabase andmebaasi tabelid ja ligipääsureeglid

Kasutuselevõtt:
1. Loo Supabase projekt aadressil https://supabase.com.
2. Ava Supabase projektis SQL Editor.
3. Ava schema.sql, kopeeri kogu sisu SQL Editorisse ja käivita.
4. Ava Supabase Project Settings -> API (või API Keys).
5. Kopeeri Project URL ja anon/publishable key.
6. Ava index.html veebibrauseris ja sisesta need rakenduse seadistuste all.
7. Loo konto e-posti ja parooliga. Kui e-posti kinnitamine on sisse lülitatud, kinnita e-kiri.

Oluline:
- ÄRA kasuta service_role võtit veebirakenduses.
- See on esimene MVP: kinnistud, eraldised ja tööde päevik töötavad pilveandmebaasiga.
- Fotode üleslaadimise kasutajaliides, pereliikmete kutsete saatmine, Metsaregistri kaardikihid, finantsmoodul ja raieplaanide kalender lisatakse järgmistes etappides.
- Pereliikmete tabel ja baasõigused on skeemis olemas, kuid kutsete haldus pole veel kasutajaliideses valmis.
- Enne päris kasutamist kontrolli RLS-poliitikad oma Supabase projektis üle.
