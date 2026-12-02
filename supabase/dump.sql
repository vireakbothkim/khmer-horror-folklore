-- Archive dump made 2026-12-02 14:08 UTC
-- Your schemas, tables, functions, policies, triggers, grants and rows, plus storage bucket settings and policies.
-- No user accounts, no keys, no photo files. Email columns are replaced with placeholders.
begin;
set local check_function_bodies = off;
set local search_path = public, extensions;

create extension if not exists pgcrypto with schema extensions;
create extension if not exists "uuid-ossp" with schema extensions;

CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  insert into public.profiles (id, username)
  values (new.id, trim(new.raw_user_meta_data->>'username'));
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.set_entry_contributor()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  new.contributor := (select username from public.profiles where id = new.owner);
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.is_reviewer()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (select 1 from public.reviewers where user_id = (select auth.uid()));
$function$
;

CREATE OR REPLACE FUNCTION public.review_entry(entry_id uuid, decision text, notes text DEFAULT NULL::text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.is_reviewer() then return false; end if;
  if decision not in ('published', 'returned') then return false; end if;
  update public.entries
  set status = decision,
      return_notes = case when decision = 'returned' then notes else return_notes end,
      returned_at = case when decision = 'returned' then now() else returned_at end
  where id = entry_id and status = 'pending';
  return found;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.get_return_notes(entry_id uuid)
 RETURNS TABLE(return_notes text, returned_at timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select e.return_notes, e.returned_at
  from public.entries e
  where e.id = get_return_notes.entry_id
    and e.owner = (select auth.uid());
$function$
;

create table public.entries (
  id uuid default gen_random_uuid() not null,
  created_at timestamp with time zone default now() not null,
  owner uuid not null,
  title_en text not null,
  title_km text,
  contributor text,
  appearance_en text,
  appearance_km text,
  story_en text not null,
  story_km text,
  source_en text not null,
  source_km text,
  place_en text not null,
  place_km text,
  media text,
  status text default 'pending'::text not null,
  return_notes text,
  returned_at timestamp with time zone,
  constraint entries_pkey PRIMARY KEY (id)
);

create table public.profiles (
  id uuid not null,
  username text not null,
  created_at timestamp with time zone default now() not null,
  constraint profiles_pkey PRIMARY KEY (id)
);

create table public.reviewers (
  user_id uuid not null,
  constraint reviewers_pkey PRIMARY KEY (user_id)
);

CREATE UNIQUE INDEX profiles_username_unique ON public.profiles USING btree (lower(TRIM(BOTH FROM username)));

insert into public.entries (id, created_at, owner, title_en, title_km, contributor, appearance_en, appearance_km, story_en, story_km, source_en, source_km, place_en, place_km, media, status, return_notes, returned_at) overriding system value select id, created_at, owner, title_en, title_km, contributor, appearance_en, appearance_km, story_en, story_km, source_en, source_km, place_en, place_km, media, status, return_notes, returned_at from json_populate_recordset(null::public.entries, '[{"id":"e4250630-a8cd-49de-9a6c-a2c49ff1fac3","created_at":"2026-11-20T14:31:57.667732+00:00","owner":"00ee2026-5172-4708-b045-f1e243561cff","title_en":"jndfvjfnvf","title_km":null,"contributor":"hourmengkim","appearance_en":"fvjn rfv bfrjivbfsrvfsvbfsv","appearance_km":null,"story_en":"dfbfgrbsfrbfsbfsdbfgnfajbnjfgnbsfgjbnfsgjngfsbngsfjbnjkfganb kjfanbnfsgb","story_km":null,"source_en":"fbsfgbfgsbg","source_km":null,"place_en":"efbvfsdbfsbf","place_km":null,"media":null,"status":"pending","return_notes":null,"returned_at":null}, 
 {"id":"a85d80d0-a8e4-4b96-9f3c-10f3a096fe70","created_at":"2026-10-31T05:03:35.843181+00:00","owner":"e282ea4c-e3a1-4497-a218-2e2aefe4a79c","title_en":"dfvfvfrvrv testing","title_km":null,"contributor":"taylorswift","appearance_en":"dfvfvfrvrvdfvfvfrvrv","appearance_km":null,"story_en":"dfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrvusernamet3$tusernamet3$tusernamet3$tusernamet3$tusernamet3$tusername","story_km":null,"source_en":"dfvfvfrvrvdfvfvfrvrvdfvfvfrvrv","source_km":null,"place_en":"dfvfvfrvrvdfvfvfrvrvdfvfvfrvrvdfvfvfrvrv","place_km":null,"media":"https://kvmoadulxtcxlntihayf.supabase.co/storage/v1/object/public/photos/e282ea4c-e3a1-4497-a218-2e2aefe4a79c/1688980e-5353-4a5c-965a-f1459de60402.png","status":"returned","return_notes":"this is nonsensical","returned_at":"2026-11-05T14:37:12.793013+00:00"}, 
 {"id":"94e18c86-5235-4358-91b6-d9a6a1400f09","created_at":"2026-11-20T14:43:20.342036+00:00","owner":"00ee2026-5172-4708-b045-f1e243561cff","title_en":"tgs","title_km":null,"contributor":"hourmengkim","appearance_en":"hbdhbvhdbfhvdf","appearance_km":null,"story_en":"fnjvbfnjhsbvfbvndjhibffbihbfibvdfibsidjfbvjfbsgjfgfgjbgfjb","story_km":null,"source_en":"dfvfv","source_km":null,"place_en":"fgbvfgbgf","place_km":null,"media":null,"status":"returned","return_notes":"jidbfiebf្នថិ្វនបិ្វបនិរថបវនិរថង្","returned_at":"2026-11-20T14:44:21.550361+00:00"}, 
 {"id":"88080b97-b75a-42ed-8c27-024736b85a35","created_at":"2026-09-26T04:23:20.220676+00:00","owner":"c838d4bb-e766-400d-87bd-7ffffb1e7bb4","title_en":"Banana Tree Ghost / Kmoch Derm Jek Chvea","title_km":"ខ្មោចដើមចេកជ្វា","contributor":"vireakbothkim","appearance_en":"Appears as an ordinary woman at first glance, but possesses terrifying supernatural anatomy when exposed, including an unrealistically long tongue and ridiculously stretchable arms capable of extending through windows to grab food or victims.","appearance_km":"លេចឡើងជាស្រ្តីធម្មតានៅពេលមើលលើកដំបូង ប៉ុន្តែមានរូបរាងដែលគួរឱ្យភ័យខ្លាច រួមមានអណ្តាតវែងហួសហេតុ និងដៃដែលអាចលាតសន្ធឹងបានយ៉ាងវែង អាចលាតឆ្លងកាត់បង្អួចដើម្បីចាប់យកម្ហូប ឬជនរងគ្រោះ។","story_en":"Rooted in domestic tragedy, this entity originates from a married woman who fell severely ill and died alone at home while her husband was away for work. Unaware of her death, the husband returned and lived alongside her corpse as if nothing had changed. The haunting truth was revealed one night when her supernatural cravings exposed her stretching limbs and elongated tongue. Terrified, the husband fled to a pagoda seeking the protection of monks. The monks established an invisible spiritual barrier, but a banana tree growing near the pagoda window bridged the gap, allowing the vengeful spirit to bypass the spell and claim his life. Consequently, rural superstition strictly forbids planting banana trees directly against house windows.","story_km":"អព្ភូតហេតុនេះកេីតមកពីស្រ្តីម្នាក់ ដែលធ្លាក់ឈឺធ្ងន់ធ្ងរ និងស្លាប់តែម្នាក់ឯងនៅផ្ទះ ខណៈដែលប្តីនាងធ្វើដំណើរចេញទៅធ្វើការ។ ដោយមិនដឹងថានាងស្លាប់ ប្តីបានត្រឡប់មកវិញ ហើយរស់នៅជាមួយសពនាងដូចជាគ្មានអ្វីប្រែប្រួល។ ការពិតដ៏គួរឱ្យភ័យខ្លាចត្រូវបានបង្ហាញនៅពេលយប់មួយ នៅពេលដែលការស្រេកឃ្លានរបស់នាងត្រូវបានបង្ហាញដោយដៃជើង និងអណ្តាតវែងរបស់នាង។ ភ័យខ្លាច ប្តីបានរត់ចោលទៅកាន់វត្ត ដើម្បីស្វែងរកការការពារពីព្រះសង្ឃ។ ព្រះសង្ឃបានសូត្រមន្តអាគម្ត ការពារពួកខ្មោច ប៉ុន្តែដើមចេកជ្វារដែលដុះនៅជិតបង្អួចវត្ត អនុញ្ញាតឱ្យព្រលឹងដែលចង់សងសឹកឆ្លងកាត់របាំងនិងទាមទារជីវិតរបស់ប្តីនាង។ ជាលទ្ធផល ដោយសារជំនឿលើអព្ភូតហេតុនេះ នៅជនបទបានហាមឃាត់យ៉ាងតឹងរ៉ឹងក្នុងការដាំដើមចេកជ្វានៅភ្ជាប់ផ្ទាល់ទៅនឹងបង្អួចផ្ទះ។","source_en":"Friends, Rural Elders, Novels, Khmer Literature, Popular Medias, Teachers","source_km":"មិត្តភក្តិ, ចាស់ទុំនៅតាមជនបទ, ប្រលោមលោក, អក្សរសិល្ប៍ខ្មែរ, ប្រព័ន្ធផ្សព្វផ្សាយពេញនិយម, គ្រូបង្រៀន","place_en":"Rural Provinces, Farmlands, and Banana groves near houses or pagodas.","place_km":"ខេត្តជនបទ ស្រែចំការ និងចំការចេកជិតផ្ទះ ឬវត្ត។","media":"/images/banana_tree_ghost.png","status":"published","return_notes":null,"returned_at":null}, 
 {"id":"2bc38bf4-f13c-4e33-976a-8c70437d3985","created_at":"2026-09-26T04:23:20.220676+00:00","owner":"c838d4bb-e766-400d-87bd-7ffffb1e7bb4","title_en":"Arak / Arak Khmer","title_km":"អារក្ស / អារក្សខ្មែរ","contributor":"vireakbothkim","appearance_en":"Invisible nature spirits and ancestor spirits. During ceremonies, they inhabit physical effigies (statues), displaying distinct clothing, postures, genders, and mannerisms according to each spirit''s character.","appearance_km":"ជាព្រលឹងដូនតានិងព្រលឹងធម្មជាតិដែលមើលមិនឃើញ។ ក្នុងពេលប្រារព្ធពិធី ពួកគេចូលសន្ធិតតាមរយៈរូបស្នង (រូប) ដោយបង្ហាញនូវសម្លៀកបំពាក់ កាយវិការ ភេទ និងអាកប្បកិរិយាយ៉ាងច្បាស់លាស់ទៅតាមចរិតរបស់អារក្សនីមួយៗ។","story_en":"In Khmer spirit and Arak belief, Araks are guardian spirits of water, land, and ancestor spirits with direct connection to the natural world, residing in large ancient trees, rivers, mountains, and fields. They act as moral guardians, protectors of natural balance, and community wellbeing. When people demonstrate respect, make offerings (such as fruits, incense, music), and uphold morality, Araks grant benevolence by providing protection, healing illness, and bringing prosperity along with bountiful harvests. However, if people disrespect nature, violate taboos, or neglect ancient rites, Araks become angry and retaliate swiftly, causing immediate sickness, severe accidents, or various disasters for transgressors until apology rituals (Arak play) are performed.","story_km":"ក្នុងជំនឿអ្នកតានិងអារក្សរបស់ខ្មែរ អារក្សគឺជាព្រលឹងម្ចាស់ទឹកម្ចាស់ដីនិងព្រលឹងដូនតាដែលមានទំនាក់ទំនងផ្ទាល់ជាមួយពិភពធម្មជាតិ ដោយរស់នៅតាមដើមឈើធំៗបុរាណ ទន្លេ ព្រៃភ្នំ និងវាលស្រែ។ ពួកគេដើរតួជាអ្នកថែរក្សាសីលធម៌ ភាពសុខដុមនៃធម្មជាតិ និងសុខុមាលភាពរបស់សហគមន៍។ កាលណា មនុស្សសម្តែងការគោរព បូជាគ្រឿងសំណែន (ដូចជាផ្លែឈើ ធូប ភ្លេង) និងប្រកាន់ខ្ជាប់នូវសីលធម៌ អារក្សនឹងផ្តល់នូវក្តីមេត្តា ដោយជួយការពារ ព្យាបាលជំងឺ និងនាំមកនូវសិរីសួស្តី ព្រមទាំងភោគផលដំណាំយ៉ាងបរិបូរណ៍។ ទោះជាយ៉ាងណាក៏ដោយ ប្រសិនបើមនុស្សប្រមាថមើលងាយធម្មជាតិ រំលោភលើតមមាត់ ឬមើលរំលងពិធីការបែបបុរាណ អារក្សនឹងខឹងសម្បារ ហើយធ្វើការសងសឹកយ៉ាងឆាប់រហ័ស ដោយធ្វើឲ្យអ្នកប្រព្រឹត្តខុសធ្លាក់ខ្លួនឈឺភ្លាមៗ ជួបគ្រោះថ្នាក់ធ្ងន់ធ្ងរ ស៊យ ឬជួបគ្រោះមហន្តរាយផ្សេងៗ រហូតទាល់តែមានការសុំខមាលទោសតាមរយៈពិធីលេងអារក្ស។","source_en":"Popular belief, Arak Musical Act and Unique Khmer folklore","source_km":"ជំនឿពេញនិយម ការសម្ដែងតន្ត្រីអារក្ស និងរឿងព្រេងនិទានខ្មែរ","place_en":"Deep Forests, Large Ancient Chrey or Banyan trees, Water sources, Mountains, Rice fields, and Ceremonial Altars across rural Cambodia.","place_km":"ព្រៃជ្រៅ ដើមជ្រៃ ឬដើមរកាធំៗ ប្រភពទឹក ភ្នំ វាលស្រែ និងអាសនៈសក្ការៈ នៅតាមជនបទក្នុងប្រទេសកម្ពុជា។","media":"/images/arak.png","status":"published","return_notes":null,"returned_at":null}, 
 {"id":"c6a67096-c110-4b05-8b14-4d65e96b774f","created_at":"2026-09-26T04:23:20.220676+00:00","owner":"c838d4bb-e766-400d-87bd-7ffffb1e7bb4","title_en":"Ancient Guardian / Neak Ta","title_km":"អ្នកតា","contributor":"vireakbothkim","appearance_en":"Rarely shows physical form, but when manifesting, appears as a highly skilled ancient Khmer warrior or a local elder master wearing white or traditional attire.","appearance_km":"កម្រនឹងបង្ហាញរូបរាងកាយណាស់ ប៉ុន្តែនៅពេលបង្ហាញខ្លួន អ្នកតាលោកលេចឡើងជាអ្នកចម្បាំងខ្មែរបុរាណដ៏ស្ទាត់ជំនាញ ឬជាលោកតាម្ចាស់ស្រុកដែលស្លៀកពាក់ស ឬសម្លៀកបំពាក់បុរាណ។","story_en":"Different from ordinary ghosts and demons, Neak Ta are powerful land guardian spirits who receive great reverence and fear. They are mostly spirits of ancient heroes, rulers, or ancestors who have bonded their destiny with a specific piece of land. Neak Ta act as spiritual protectors for entire villages, ensuring good harvests, rain, and protection from evil spirits. However, they demand strict morality from living humans; if people disrespect the land, violate moral standards, or destroy nature, Neak Ta become angry, causing disasters or severe illness until apology ceremonies (Neak Ta release) are held.","story_km":"ខុសពីខ្មោចព្រាយបិសាចទូទៅ អ្នកតា គឺជាអ្នកថែរក្សាទឹកដីដ៏មានអំណាច និងទទួលបានការគោរពកោតខ្លាចយ៉ាងខ្លាំង។ ពួកគេភាគច្រើនជាព្រលឹងនៃវីរបុរសបុរាណ អ្នកគ្រប់គ្រង ឬបុព្វបុរសដែលបានភ្ជាប់និស្ស័យជាមួយទឹកដីជាក់លាក់ណាមួយ។ អ្នកតា ដើរតួជាអ្នកការពារខាងវិញ្ញាណសម្រាប់ភូមិទាំងមូល ដោយធានាបាននូវផលដំណាំល្អ ទឹកភ្លៀង និងការការពារពីបិសាចអាក្រក់។ ទោះជាយ៉ាងណាក៏ដោយ ពួកគេទាមទារសីលធម៌យ៉ាងម៉ឺងម៉ាត់ពីមនុស្សរស់នៅ ប្រសិនបើមើលងាយទឹកដី បំពានកម្រិតសីលធម៌ ឬបំផ្លាញធម្មជាតិ នឹងធ្វើឱ្យអ្នកតាខឹង បណ្តាលឱ្យមានគ្រោះមហន្តរាយ ឬជំងឺសាហាវ រហូតទាល់តែមានពិធីសុំខមាទោសត្រូវបានប្រារព្ធឡើង។","source_en":"Early Khmer ancestor Neak Ta belief, Village community customs, and historical land traditions","source_km":"ជំនឿអ្នកតាដើមដំបូងរបស់ជនជាតិខ្មែរ ទំនៀមទម្លាប់សហគមន៍ភូមិ និងប្រពៃណីទឹកដីប្រវត្តិសាស្ត្រ","place_en":"Large statues, Small wooden Neak Ta shrines (Aranh) at village entrances, under large chrey trees, or near mountain peaks","place_km":"រូបសំណាកធំៗ រោងអ្នកតាឈើតូចៗ (អារ៉ាញ់) នៅច្រកចូលភូមិ ក្រោមដើមជ្រៃធំៗ ឬនៅជិតកំពូលភ្នំ","media":"/images/nakta.jpg","status":"published","return_notes":null,"returned_at":null}, 
 {"id":"99f87ded-2218-4117-a7dc-eb7a48e38e9f","created_at":"2026-11-05T04:59:33.288402+00:00","owner":"e282ea4c-e3a1-4497-a218-2e2aefe4a79c","title_en":"nfkjnvorfnvronvrf","title_km":null,"contributor":"taylorswift","appearance_en":"nfkjnvorfnvronvrfnfkjnvorfnvronvrfnfkjnvorfnvronvrf","appearance_km":null,"story_en":"nfkjnvorfnvronvrfnfkjnvorfnvronvrfnfkjnvorfnvronvrfnfkjnvorfnvronvrfnfkjnvorfnvronvrfnfkjnvorfnvronvrfnfkjnvorfnvronvrfnfkjnvorfnvronvrfnfkjnvorfnvronvrfnfkjnvorfnvronvrf","story_km":null,"source_en":"nfkjnvorfnvronvrf","source_km":null,"place_en":"nfkjnvorfnvronvrf","place_km":null,"media":null,"status":"returned","return_notes":"testttttt","returned_at":"2026-11-05T05:41:13.773371+00:00"}, 
 {"id":"6f93cd57-fa55-4ab5-9ba7-46d00be800c9","created_at":"2026-10-24T04:03:47.276069+00:00","owner":"e282ea4c-e3a1-4497-a218-2e2aefe4a79c","title_en":"ffffffftesttest2","title_km":"ffff","contributor":"taylorswift","appearance_en":"fffffffffffffffffffffffffffffff","appearance_km":"ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff","story_en":"ffffffffffffffffffffffffffffffffffffffffffffffffff","story_km":null,"source_en":"ffffffffffffff","source_km":null,"place_en":"fffffffv","place_km":null,"media":null,"status":"returned","return_notes":"testing the number of entry if it updates","returned_at":"2026-11-05T05:13:41.864071+00:00"}, 
 {"id":"2832efa9-f461-44a6-8c31-c5c7821afc0b","created_at":"2026-10-24T05:04:41.438024+00:00","owner":"e282ea4c-e3a1-4497-a218-2e2aefe4a79c","title_en":"hskdfkdbjsk","title_km":null,"contributor":"taylorswift","appearance_en":"hskdfkdbjsk hskdfkdbjsk hskdfkdbjsk hskdfkdbjsk hskdfkdbjsk hskdfkdbjsk","appearance_km":null,"story_en":"hskdfkdbjsk hskdfkdbjsk hskdfkdbjsk hskdfkdbjsk hskdfkdbjsk hskdfkdbjsk","story_km":null,"source_en":"higchh","source_km":null,"place_en":"jgvhiiij","place_km":null,"media":"https://kvmoadulxtcxlntihayf.supabase.co/storage/v1/object/public/photos/e282ea4c-e3a1-4497-a218-2e2aefe4a79c/42883bfc-0c3d-49af-a865-2f73dd6aa04e.jpeg","status":"returned","return_notes":null,"returned_at":null}, 
 {"id":"308291a8-2b9d-48dd-adf7-6ce7c0718551","created_at":"2026-10-24T04:36:13.54178+00:00","owner":"e282ea4c-e3a1-4497-a218-2e2aefe4a79c","title_en":"waiting politely go back test return 2","title_km":null,"contributor":"taylorswift","appearance_en":null,"appearance_km":null,"story_en":"This is a test story that is long enough to pass the fifty character minimum. test","story_km":null,"source_en":"Attack test","source_km":null,"place_en":"Attack test","place_km":null,"media":null,"status":"returned","return_notes":"return 2","returned_at":"2026-11-05T05:42:41.489249+00:00"}, 
 {"id":"af617b4b-2895-4b13-b48b-81c685ff59ec","created_at":"2026-11-06T05:00:56.133333+00:00","owner":"00ee2026-5172-4708-b045-f1e243561cff","title_en":"Water Ghost","title_km":"ខ្មោចទឹក","contributor":"hourmengkim","appearance_en":"Rarely seen fully, as they spend most of their time submerged. When they are glimpsed or encountered, they are described in highly unsettling, waterlogged details.","appearance_km":"គេកម្រនឹងឃើញពួកវាទាំងអស់ណាស់ ព្រោះពួកវាចំណាយពេលភាគច្រើននៅក្នុងទឹក។ នៅពេលដែលមានគេឃើញ ឬជួបប្រទះពួកវា គេតែងពណ៌នាពីពួកវាក្នុងលក្ខណៈ ដែលគួរឱ្យខ្លាចយ៉ាងខ្លាំង ហាក់ដូចជាបណ្តែតដែលនៅក្នុងទឹកជ្រៅពេក","story_en":"A water ghost is the spirit of someone who tragically drowned, committed suicide in the water, or was murdered and dumped into a river. Because they died violently, their soul is trapped in the freezing depths. The ghost cannot move on to the afterlife or be reincarnated until it forces someone else to take its place. They wait for unsuspecting swimmers, fishermen, or people walking too close to the water''s edge. They will mimic the cries of a drowning child, tug at a swimmer''s ankles, or create sudden, unnatural whirlpools to drag the victim down. Once the victim drowns, their soul becomes the new water ghost, freeing the old spirit to finally leave.","story_km":"ខ្មោចទឹក គឺជាវិញ្ញាណរបស់មនុស្សដែលបានស្លាប់ដោយសារលង់ទឹកក្នុងហេតុការណ៍ដ៏សោកសង្រេង ធ្វើអត្តឃាតក្នុងទឹក ឬត្រូវបានគេសម្លាប់រួចទម្លាក់សាកសពចូលទៅក្នុងទឹក។ ដោយសារតែពួកគេបានស្លាប់ក្នុងលក្ខណៈដ៏ឃោរឃៅ វិញ្ញាណរបស់ពួកគេក៏ត្រូវជាប់គាំងនៅក្នុងជម្រៅទឹកដ៏ត្រជាក់។ ខ្មោចទាំងនោះមិនអាចទៅកាន់បរលោក ឬចាប់កំណើតថ្មីបានឡើយ លុះត្រាតែពួកគេអាចបង្ខំឱ្យអ្នកដទៃមកជំនួសកន្លែងរបស់ខ្លួន។ ពួកវាចាំចាប់យកអ្នកហែលទឹក អ្នកនេសាទ ឬអ្នកដែលដើរនៅជិតមាត់ទឹកពេកដោយមិនបានប្រុងប្រយ័ត្ន។ ពួកវាអាចធ្វើត្រាប់តាមសំឡេងក្មេងកំពុងលង់ទឹក មកចាប់ទាញកជើងអ្នកហែលទឹក ឬបង្កើតជាវង់ទឹកគួចដ៏ចម្លែកភ្លាមៗ ដើម្បីទាញជនរងគ្រោះឱ្យលិចចុះទៅក្រោម។ នៅពេលដែលជនរងគ្រោះលង់ទឹកស្លាប់ វិញ្ញាណរបស់បុគ្គលនោះនឹងក្លាយទៅជាខ្មោចទឹកជំនួសវិញ ដែលអនុញ្ញាតឱ្យវិញ្ញាណចាស់អាចចាកចេញទៅបាន។","source_en":"Grandparents, Elders, Folklore, Novels","source_km":"ជីដូនជីតា, មនុស្សចាស់ទុំ, រឿងព្រេងនិទាន, ប្រលោមលោក","place_en":"Deep Rivers, Murky Lakes, Reservoirs, Dark Ponds, Whirlpools, Tricky Current","place_km":"ទន្លេជ្រៅៗ, បឹងទឹកលក់, អាងស្តុកទឹក, ត្រពាំងទឹកងងឹត, ទឹកកួច និងចរន្តទឹកដែលបង្កគ្រោះថ្នាក់","media":"https://kvmoadulxtcxlntihayf.supabase.co/storage/v1/object/public/photos/00ee2026-5172-4708-b045-f1e243561cff/2760fa08-eebf-40b4-b54f-a650e8e63ef6.jpg","status":"published","return_notes":null,"returned_at":null}, 
 {"id":"0d6f12c9-c24c-42c5-bf30-9c843330d24f","created_at":"2026-11-03T07:34:34.780872+00:00","owner":"0e4b3db8-1c0f-4e81-941c-8da0ce20f837","title_en":"waiting politely","title_km":null,"contributor":null,"appearance_en":null,"appearance_km":null,"story_en":"This is a much longer test story description designed to pass the database length check constraints successfully.","story_km":null,"source_en":"Market run","source_km":null,"place_en":"Siem Reap","place_km":null,"media":null,"status":"returned","return_notes":"testing","returned_at":"2026-11-05T04:55:16.337749+00:00"}, 
 {"id":"83230a45-3901-4a9e-84af-d4da2c0bfa8e","created_at":"2026-11-03T07:06:55.002849+00:00","owner":"0e4b3db8-1c0f-4e81-941c-8da0ce20f837","title_en":"hiiiiiiiiiiiefw","title_km":null,"contributor":null,"appearance_en":null,"appearance_km":null,"story_en":"fneiioargeosjgoirjoisejogiroiejsgijeisjgseiorgjsejgjseroigjerrgsrgsegesgsegresgesrg","story_km":null,"source_en":"ewafew","source_km":"fegfsrfewefwf","place_en":"fewffew","place_km":"jojijiojiojiojoijijoij","media":null,"status":"returned","return_notes":null,"returned_at":null}, 
 {"id":"35619a0c-f0ba-4beb-b21e-75688bc059b1","created_at":"2026-09-26T04:23:20.220676+00:00","owner":"c838d4bb-e766-400d-87bd-7ffffb1e7bb4","title_en":"Preta / Pret / Hungry Ghost","title_km":"ប្រេត / ប្រែត","contributor":"vireakbothkim","appearance_en":"Grotesque and emaciated human-like entities resulting from negative karmic reincarnation. They possess severely malnourished, skeletal bodies, a neck as narrow as a needle, a distended rounded belly, hairy skin, and an exhausted appearance reflecting absolute starvation.","appearance_km":"មានរូបរាងស្រដៀងនឹងមនុស្ស ប៉ុន្តែមានសភាពអាក្រក់គួរឱ្យខ្លាច និងស្គមស្គាំងខ្លាំង ខ្ពស់ ដែលកើតឡើងពីផលនៃកម្មអាក្រក់ក្នុងជាតិមុន។ ពួកវាមានរាងកាយស្គមរីងរៃរហូតឃើញឆ្អឹង មានកតូចដូចម្ជុល ពោះប៉ោងមូល មានរោមដុះលើស្បែក និងមានរូបរាងហត់នឿយអស់កម្លាំង ដែលឆ្លុះបញ្ចាំងឱ្យឃើញពីភាពអត់ឃ្លានយ៉ាងធ្ងន់ធ្ងរបំផុត។","story_en":"Pretas are souls trapped in a state of eternal torment due to extreme greed, selfishness, and material obsession in their past lives. Because of their needle-thin necks, they cannot consume normal food without it turning to fire or ash. During the 15-day Pchum Ben festival in Cambodia, families perform ceremonies and offerings (usually rice balls and fruits) to appease these wandering spirits, hoping to transfer merit and alleviate their suffering.","story_km":"ប្រេតគឺជាវិញ្ញាណដែលជាប់នៅក្នុងស្ថានភាពទារុណកម្មអស់កល្ប ដោយសារតែលោភលន់ខ្លាំងក្នុងជាតិមុន។ ដោយសារតែករបស់ពួកគេស្ដើងដូចម្ជុល ពួកគេមិនអាចស៊ីម្ហូបធម្មតាបាន។ ក្នុងអំឡុងពិធីបុណ្យភ្ជុំបិណ្ឌរយៈពេល១៥ថ្ងៃនៅកម្ពុជា មនុស្សម្នាធ្វើពិធីបោះបាយបិណ្ទ ដើម្បីធ្វើឱ្យវិញ្ញាណដើរល្ហិតល្ហៃទាំងនេះស្ងប់ស្ងាត់ ដោយសង្ឃឹមថាបាននឹងផ្ទេរបុណ្យ និងបន្ធូរបន្ថយការឈឺចាប់របស់ពួកគេខ្លះ។","source_en":"Buddhist scripture (Tripitaka), Theravada monastic teachings, and traditional Pchum Ben ceremonies.","source_km":"គម្ពីរព្រះពុទ្ធសាសនា (ត្រៃបិដក) ការបង្រៀនរបស់ព្រះសង្ឃថេរវាទ និងពិធីបុណ្យភ្ជុំបិណ្ឌប្រពៃណី។","place_en":"Buddhist pagodas","place_km":"វត្តព្រះពុទ្ធសាសនា","media":"https://kvmoadulxtcxlntihayf.supabase.co/storage/v1/object/public/photos/c838d4bb-e766-400d-87bd-7ffffb1e7bb4/d35e2fbf-3bfa-4c06-8f72-2aea995d3993.jpg","status":"published","return_notes":null,"returned_at":null}, 
 {"id":"ca1ab932-e724-478f-a2e0-5d6c655c5003","created_at":"2026-09-26T04:23:20.220676+00:00","owner":"c838d4bb-e766-400d-87bd-7ffffb1e7bb4","title_en":"Sudden Death Ghost / Kmoch Tay Horng","title_km":"ខ្មោចតៃហោង","contributor":"vireakbothkim","appearance_en":"They appear to have all the anatomies the same as humans as their spirits are recent and still wondering around. They usually appear as the moment they passed but with horrific appearance.","appearance_km":"ពួកគេហាក់ដូចជាមានរាងកាយដូចមនុស្សដែរ ដោយសារតែវិញ្ញាណរបស់ពួកវាទើបតែចាកចេញពីសង្ខារ ហើយនៅតែវង្វេងវង្វាន់នៅឡើយ។ ជាធម្មតា ពួកគេបង្ហាញខ្លួនក្នុងសភាពដូចពេលដែលពួកវាស្លាប់ ប៉ុន្តែមានរូបរាងគួរឱ្យខ្លាចបំផុត។","story_en":"Tay Horng are bound to locations where their life''s work was interrupted. They might haunt old offices, workshops, or homes, repeatedly attempting to complete what they left undone. Offerings of tools, documents, or symbolic items related to their unfinished tasks alongside Buddhist prayers, can help release their attachment and allow them to move on to the afterlife.","story_km":"តាយហុង ត្រូវបានភ្ជាប់ទៅនឹងទីកន្លែងដែលដែលគេស្លាប់។ ពួកគេអាចនឹងលងបន្លាចការិយាល័យចាស់ ហាងជួសជុល ឬផ្ទះដដែលៗដើម្បីបញ្ចប់ការងារដែលនៅមិនទាន់រួចរាល់។ ការបូជានូវឧបករណ៍ ឯកសារ ឬវត្ថុសំខាន់ទាក់ទងនឹងកិច្ចការដែលមិនទាន់រួចរាល់របស់ពួកគេ រួមជាមួយការបន់ស្រន់តាមព្រះពុទ្ធសាសនា អាចជួយដោះលែងការភ្ជាប់របស់ពួកគេ និងអនុញ្ញាតឱ្យពួកគេបន្តទៅកាន់ជីវិតបន្ទាប់។","source_en":"Workplace legends, Ancestral family stories, and Modern urban ghost tales","source_km":"រឿងព្រេងនៅកន្លែងធ្វើការ រឿងគ្រួសារបុព្វបុរស និងរឿងខ្មោចទីក្រុងទំនើប","place_en":"Old workplaces, abandoned factories, incomplete construction sites, and homes of deceased individuals","place_km":"កន្លែងធ្វើការចាស់ រោងចក្របោះបង់ចោល ទីកន្លែងសាងសង់មិនទាន់រួចរាល់ និងផ្ទះរបស់បុគ្គលដែលស្លាប់","media":"/images/tay_horng.webp","status":"published","return_notes":null,"returned_at":null}, 
 {"id":"b0a3e146-c985-469f-95f8-a8e823dd62ae","created_at":"2026-09-26T04:23:20.220676+00:00","owner":"c838d4bb-e766-400d-87bd-7ffffb1e7bb4","title_en":"Preay","title_km":"ព្រាយ","contributor":"vireakbothkim","appearance_en":"Ghosts resulting from sudden, violent, or untimely deaths, particularly accidents, murders, or suicides. They appear as translucent, distressed human figures, often re-enacting their final moments or lingering at the site of their death.","appearance_km":"ខ្មោចដែលកើតឡើងពីការស្លាប់ភ្លាមៗ ជាពិសេសគ្រោះថ្នាក់ ការត្រូវគេសម្លាប់ ឬ ការសម្លាប់ខ្លួន។ ពួកព្រាយច្រេីនលេចឡើងជារូបដូចជាមនុស្ស រាងកាយដក់ជាប់នឹងការឈឺចាប់នាពេលវេលាចុងក្រោយរបស់ពួកគេ ឬនៅតែជាប់នៅកន្លែងស្លាប់របស់ពួកគេ។","story_en":"Preay are spirits of individuals who died with intense unresolved emotions, shock, rage, or profound regret. Because their lives ended abruptly with unfinished business, anger, or sudden terror, their souls remain bound to this world. It is believed they constantly haunt the incident location until traditional Buddhist merit-making ceremonies, prayers, or monk-led exorcism rites are performed to release them.","story_km":"ព្រាយគឺជាវិញ្ញាណរបស់បុគ្គលដែលស្លាប់ដោយភ្លាមៗ ការភ្ញាក់ផ្អើល កំហឹង ឬសេចក្តីសោកសង្រេងយ៉ាងជ្រាលជ្រៅ។ ដោយសារតែជីវិតរបស់ពួកគេបានបញ្ចប់យ៉ាងរហ័ស កំហឹង ឬការភិតភ័យភ្លាមៗ ព្រលឹងរបស់ពួកគេនៅតែជាប់ជំពាក់នឹងលោកិយនេះ។ គេជឿថាពួកគេតែងតែលងបន្លាចនៅទីតាំងកើតហេតុ រហូតទាល់តែមានការធ្វើបុណ្យតាមប្រពៃណីព្រះពុទ្ធសាសនា ការបន់ស្រន់ ឬពិធីរំដោះគ្រោះដោយព្រះសង្ឃ។","source_en":"Oral storytelling by parents, grandparents, teachers, friends, novels, khmer literature and popular media tales.","source_km":"រឿងរ៉ាវនិយាយតៗគ្នាដោយឪពុកម្តាយ ជីដូនជីតា គ្រូបង្រៀន មិត្តភក្តិ រឿងប្រឡោមលោក អក្សរសិល្ប៍ខ្មែរ និងរឿងព្រេងប្រជាប្រិយ។","place_en":"Bridge approaches, Rural Roads, Forest, Abandoned Buildings, Houses, Hospital Rooms","place_km":"គល់ស្ពាន, ផ្លូវជនបទ, ព្រៃឈើ, អគារដែលគេបោះបង់ចោល, ផ្ទះ, បន្ទប់ក្នុងមន្ទីរពេទ្យ","media":"/images/preay.jpg","status":"published","return_notes":null,"returned_at":null}, 
 {"id":"c00a35c3-cb72-4b8b-9607-c1f494d1a5cb","created_at":"2026-09-26T04:23:20.220676+00:00","owner":"c838d4bb-e766-400d-87bd-7ffffb1e7bb4","title_en":"Khmer Elves / Mrenh Kongveal","title_km":"ម្រេញគង្វាល / ម្រេញ","contributor":"vireakbothkim","appearance_en":"Appears as a group of small children or minor deities invisible to adult human eyes, wearing simple ancient loincloths or farmer attire.","appearance_km":"លេចឡើងជាក្រុមកុមារតូចៗ ឬអាទិទេពតូចៗ ដែលភ្នែកមនុស្សធំមើលមិនឃើញ ស្លៀកក្បិនបុរាណសាមញ្ញ ឬសម្លៀកបំពាក់អ្នកស្រែចំការ។","story_en":"Mrenh Kongveal are special nature guardians with deep connection to nature, wildlife, and herds. Called ''jungle herders,'' they are believed to watch over and protect animals, especially elephants, buffaloes, and cattle. Although they can be mischievous, quirky, and enjoy playing tricks on humans such as hiding tools or tangling animal fur. They are fundamentally good-hearted. Most Cambodian people consider them household guardian spirits, regularly offering children''s toys, snacks, and small clothes at small altars to request peace and protection for children or livestock.","story_km":"ម្រេញគង្វាល គឺជាអ្នកថែរក្សាធម្មជាតិដ៏ពិសេស ដែលមានទំនាក់ទំនងយ៉ាងជិតស្និទ្ធជាមួយធម្មជាតិ សត្វព្រៃ និងហ្វូងសត្វពាហនៈ។ ត្រូវបានគេហៅថាជា ''អ្នកគង្វាលព្រៃ'' គេជឿថាពួកគេមើលថែ និងការពារសត្វ ពិសេសគឺដំរី ក្របី និងគោ។ ទោះបីជាពួកគេអាចមានចរិតខូច ខុសប្លែក និងចូលចិត្តលេងសើចជាមួយមនុស្ស ដូចជាលាក់ឧបករណ៍ ឬក្រញ៉ាញ់រោមសត្វក៏ដោយ ក៏ពួកគេមានចិត្តល្អ។ ប្រជាជនកម្ពុជាភាគច្រើនចាត់ទុកពួកគេជាអ្នកតាថែរក្សាផ្ទះ ដោយតែងតែថ្វាយប្រដាប់ក្មេងលេង នំចំណី និងខោអាវតូចៗនៅអាសនៈតូចៗដើម្បីសុំសេចក្តីសុខ និងការពារកូនចៅ ឬសត្វពាហនៈ។","source_en":"Pre-Buddhist animist ancestor belief, Agricultural folklore, and Generations of farmer narratives","source_km":"ជំនឿអ្នកតាដើមដំបូងមុនព្រះពុទ្ធសាសនា រឿងព្រេងក្នុងវិស៏យកសិកម្ម និងការរៀបរាប់របស់អ្នកស្រែចំការជាច្រើនជំនាន់","place_en":"Animal grazing fields, deep forests, large ancient trees, and small offering altars within homes","place_km":"វាលស្មៅទ័ពសត្វ ព្រៃជ្រៅ ដើមឈើបុរាណធំៗ និងអាសនៈសែនប្រែននៅក្នុងផ្ទះ","media":"/images/mrenh.jpeg","status":"published","return_notes":null,"returned_at":null}, 
 {"id":"5baa60a8-50c3-4662-a411-529140c368ee","created_at":"2026-09-26T04:23:20.220676+00:00","owner":"c838d4bb-e766-400d-87bd-7ffffb1e7bb4","title_en":"Ahp / Krasue","title_km":"អាប","contributor":"vireakbothkim","appearance_en":"A disembodied floating female head accompanied by dangling, glowing visceral human organs (heart, lungs, and intestines). It features sharp, piercing eyes, a heart that visibly flickers and pulses with a red light, and long hair trailing wildly in the midnight wind.","appearance_km":"ក្បាលស្ត្រីមួយដែលអណ្តែតដោយគ្មានដងខ្លួន អមដោយសរីរាង្គខាងក្នុងរបស់មនុស្ស (បេះដូង សួត និងពោះវៀន) ដែលយោលចុះក្រោម និងបញ្ចេញពន្លឺពណ៍ក្រហម។ វាមានគូភ្នែកមុតស្រួច មានបេះដូងមួយ និងលោតបញ្ចេញពន្លឺពណ៌ក្រហមយ៉ាងច្បាស់ ហើយមានសក់វែងសាយភាយរញ៉េរញ៉ៃទៅតាមខ្យល់នៅពាក់កណ្តាលអធ្រាត្រ។","story_en":"Ahp is a parasitic supernatural curse that attaches itself to a host. It requires a human host to survive and hunt, typically passing down generationally or through accidental ingestion of cursed spells or spit. By night, the head detaches from the body to feed. It is notorious for scavenging livestock blood and organsឦ leaving behind bloody, hollowed-out chicken coops and is deeply feared for craving the blood and organs of human newborns or pregnant women. Once a host body becomes weak or unviable, the curse seeks out a new young woman, perpetuating a relentless cycle of horror.","story_km":"អាបគឺជាបណ្តាសាអព្ភូតហេតុដូចជាពពួកប៉ារាសិតដែលអាចរស់បានដោយមានម្ចាស់តភ្ជាប់ខ្លួន។ វាត្រូវការម្ចាស់មនុស្សដើម្បីរស់។ ដោយជាធម្មតា អាបកេីតមានពីពូជពង្ស ឬតាមរយៈការស៊ីបំណែកបណ្តាសា ឬស្លាក់ដោយចៃដន្យ។ កាលណាយប់មកដល់ ក្បាលនឹងផ្តាច់ចេញពីខ្លួនដើម្បីហោះរកចំណីស៊ី។ វាស៊ីឈាម សរីរាង្គសត្វចិញ្ចឹម ឈាមនិងសរីរាង្គទារកដែលទេីបកេីត ឬស្រ្តីមានគភ៌។ នៅពេលដែលរាងកាយម្ចាស់ក្លាយខ្សោយ ឬមិនអាចបន្តប្រើប្រាស់បានទៀត បណ្តាសាអាបនឹងស្វែងរកស្រ្តីវ័យក្មេងថ្មី ដេីម្បីបន្តវដ្តភ័យខ្លាចដែលគ្មានទីបញ្ចប់។","source_en":"Novels, Khmer Literatures, Grandparents, Local traditional healers, and Regional urban legends","source_km":"ប្រលោមលោក អក្សរសិល្ប៍ខ្មែរ ជីដូនជីតា អ្នកព្យាបាលតាមបែបបុរាណក្នុងតំបន់ និងរឿងព្រេងនិទានតាមតំបន់នានា","place_en":"Rural villages, Isolated farmlands, animal coops, Maternity hospitals, and Large, dense ancient trees.","place_km":"ភូមិជនបទ ស្រែចំការដាច់ស្រយាល ក្រោលសត្វ មន្ទីរពេទ្យសម្រាលកូន និងដើមឈើបុរាណធំៗដុះក្រាស់។","media":"/images/krasue.jpg","status":"published","return_notes":null,"returned_at":null}, 
 {"id":"ee45a415-3a08-4bf2-b805-5d83d903db30","created_at":"2026-11-20T07:44:24.798362+00:00","owner":"f13db588-15fa-48ae-bc3e-15c04cf09f17","title_en":"Kmoch Kampong (Can Ghost)","title_km":null,"contributor":"vibecoder","appearance_en":"Appears as a wandering spirit tied to an empty tin can, often unseen except for the rattling can moving on its own, or manifesting as a shadowy figure nearby.","appearance_km":null,"story_en":"Kmoch Kampong is a mischievous or lonely spirit attached to an empty tin can. When someone kicks or steps on a seemingly ordinary can along a dark path, the spirit follows them home or startles them with unexplained rattling and rolling noises. Sometimes believed to be a lonely ghost seeking attention or a spirit trapped near discarded items, elders warn travelers not to carelessly kick cans at night to avoid inviting the spirit to follow them.","story_km":null,"source_en":"Traditional Cambodian folklore, oral storytelling passed down through generations, and local rural legends.","source_km":null,"place_en":"Quiet village paths, abandoned yards, rural roadsides, and trash heaps at night.","place_km":null,"media":null,"status":"pending","return_notes":null,"returned_at":null}]');

insert into public.profiles (id, username, created_at) overriding system value select id, username, created_at from json_populate_recordset(null::public.profiles, '[{"id":"c838d4bb-e766-400d-87bd-7ffffb1e7bb4","username":"vireakbothkim","created_at":"2026-10-09T07:47:45.016583+00:00"}, 
 {"id":"e282ea4c-e3a1-4497-a218-2e2aefe4a79c","username":"taylorswift","created_at":"2026-10-09T07:55:43.201856+00:00"}, 
 {"id":"00ee2026-5172-4708-b045-f1e243561cff","username":"hourmengkim","created_at":"2026-11-06T04:39:22.003012+00:00"}, 
 {"id":"f13db588-15fa-48ae-bc3e-15c04cf09f17","username":"vibecoder","created_at":"2026-11-20T07:39:20.519186+00:00"}]');

insert into public.reviewers (user_id) overriding system value select user_id from json_populate_recordset(null::public.reviewers, '[{"user_id":"c838d4bb-e766-400d-87bd-7ffffb1e7bb4"}]');

alter table public.entries add constraint title_en_length_check CHECK (((char_length(TRIM(BOTH FROM title_en)) >= 3) AND (char_length(TRIM(BOTH FROM title_en)) <= 50))) NOT VALID;
alter table public.entries add constraint title_km_length_check CHECK (((title_km IS NULL) OR ((char_length(TRIM(BOTH FROM title_km)) >= 3) AND (char_length(TRIM(BOTH FROM title_km)) <= 100)))) NOT VALID;
alter table public.entries add constraint appearance_en_length_check CHECK (((appearance_en IS NULL) OR ((char_length(TRIM(BOTH FROM appearance_en)) >= 10) AND (char_length(TRIM(BOTH FROM appearance_en)) <= 500)))) NOT VALID;
alter table public.entries add constraint appearance_km_length_check CHECK (((appearance_km IS NULL) OR ((char_length(TRIM(BOTH FROM appearance_km)) >= 10) AND (char_length(TRIM(BOTH FROM appearance_km)) <= 1000)))) NOT VALID;
alter table public.entries add constraint story_en_length_check CHECK (((char_length(TRIM(BOTH FROM story_en)) >= 50) AND (char_length(TRIM(BOTH FROM story_en)) <= 1000))) NOT VALID;
alter table public.entries add constraint story_km_length_check CHECK (((story_km IS NULL) OR ((char_length(TRIM(BOTH FROM story_km)) >= 75) AND (char_length(TRIM(BOTH FROM story_km)) <= 2000)))) NOT VALID;
alter table public.entries add constraint source_en_length_check CHECK (((char_length(TRIM(BOTH FROM source_en)) >= 5) AND (char_length(TRIM(BOTH FROM source_en)) <= 200))) NOT VALID;
alter table public.entries add constraint source_km_length_check CHECK (((source_km IS NULL) OR ((char_length(TRIM(BOTH FROM source_km)) >= 10) AND (char_length(TRIM(BOTH FROM source_km)) <= 500)))) NOT VALID;
alter table public.entries add constraint place_en_length_check CHECK (((char_length(TRIM(BOTH FROM place_en)) >= 5) AND (char_length(TRIM(BOTH FROM place_en)) <= 200))) NOT VALID;
alter table public.entries add constraint place_km_length_check CHECK (((place_km IS NULL) OR ((char_length(TRIM(BOTH FROM place_km)) >= 5) AND (char_length(TRIM(BOTH FROM place_km)) <= 500)))) NOT VALID;
alter table public.profiles add constraint profiles_username_check CHECK (((char_length(TRIM(BOTH FROM username)) >= 3) AND (char_length(TRIM(BOTH FROM username)) <= 30))) NOT VALID;
alter table public.entries add constraint entries_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'published'::text, 'returned'::text]))) NOT VALID;
alter table public.entries add constraint entries_owner_fkey FOREIGN KEY (owner) REFERENCES auth.users(id) NOT VALID;
alter table public.profiles add constraint profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE NOT VALID;
alter table public.reviewers add constraint reviewers_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) NOT VALID;

alter table public.entries enable row level security;
alter table public.profiles enable row level security;
alter table public.reviewers enable row level security;

drop policy if exists "anyone can read published entries" on public.entries;
create policy "anyone can read published entries" on public.entries as PERMISSIVE for SELECT to public
  using (((status = 'published'::text) OR (( SELECT auth.uid() AS uid) = owner) OR ( SELECT is_reviewer() AS is_reviewer)));

drop policy if exists "owners add their own entries" on public.entries;
create policy "owners add their own entries" on public.entries as PERMISSIVE for INSERT to authenticated
  with check (((( SELECT auth.uid() AS uid) = owner) AND (status = 'pending'::text)));

drop policy if exists "owners delete their own entries" on public.entries;
create policy "owners delete their own entries" on public.entries as PERMISSIVE for DELETE to authenticated
  using ((auth.uid() = owner));

drop policy if exists "owners edit their own entries" on public.entries;
create policy "owners edit their own entries" on public.entries as PERMISSIVE for UPDATE to authenticated
  using ((( SELECT auth.uid() AS uid) = owner))
  with check (((( SELECT auth.uid() AS uid) = owner) AND ((status = 'pending'::text) OR ( SELECT is_reviewer() AS is_reviewer))));

drop policy if exists "anyone can read profiles" on public.profiles;
create policy "anyone can read profiles" on public.profiles as PERMISSIVE for SELECT to public
  using (true);

drop policy if exists "contributors delete their own photos" on storage.objects;
create policy "contributors delete their own photos" on storage.objects as PERMISSIVE for DELETE to authenticated
  using (((bucket_id = 'photos'::text) AND ((storage.foldername(name))[1] = ( SELECT (auth.uid())::text AS uid))));

drop policy if exists "contributors upload into their own folder" on storage.objects;
create policy "contributors upload into their own folder" on storage.objects as PERMISSIVE for INSERT to authenticated
  with check (((bucket_id = 'photos'::text) AND ((storage.foldername(name))[1] = ( SELECT (auth.uid())::text AS uid))));

drop trigger if exists on_auth_user_created on auth.users;
CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION handle_new_user();
CREATE TRIGGER entries_set_contributor BEFORE INSERT ON public.entries FOR EACH ROW EXECUTE FUNCTION set_entry_contributor();

revoke all on table public.entries from anon, authenticated;
grant delete, insert, maintain, references, select, trigger, truncate on table public.entries to anon;
grant delete, insert, maintain, references, select, trigger, truncate on table public.entries to authenticated;
revoke all on table public.profiles from anon, authenticated;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.profiles to anon;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.profiles to authenticated;
revoke all on table public.reviewers from anon, authenticated;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.reviewers to anon;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.reviewers to authenticated;

revoke all on function handle_new_user() from public, anon, authenticated;
grant execute on function handle_new_user() to public;
grant execute on function handle_new_user() to anon;
grant execute on function handle_new_user() to authenticated;
revoke all on function set_entry_contributor() from public, anon, authenticated;
grant execute on function set_entry_contributor() to public;
grant execute on function set_entry_contributor() to anon;
grant execute on function set_entry_contributor() to authenticated;
revoke all on function is_reviewer() from public, anon, authenticated;
grant execute on function is_reviewer() to public;
grant execute on function is_reviewer() to anon;
grant execute on function is_reviewer() to authenticated;
revoke all on function review_entry(uuid,text,text) from public, anon, authenticated;
grant execute on function review_entry(uuid,text,text) to authenticated;
revoke all on function get_return_notes(uuid) from public, anon, authenticated;
grant execute on function get_return_notes(uuid) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values ('photos', 'photos', 't', '5242880', '{image/jpeg,image/png,image/webp}') on conflict (id) do nothing;

commit;