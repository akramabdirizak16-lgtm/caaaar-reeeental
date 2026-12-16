# Northstar Rentals

A Flutter car rental management app built with Material 3 and Provider. Supabase Auth manages sign-in, Postgres stores each account's fleet, customers, and bookings, and Supabase Storage stores uploaded car photos. Appearance preferences and activity history remain on the device.

## Set up Supabase

1. In the Supabase SQL Editor, run [`supabase/schema.sql`](./supabase/schema.sql) to create the tables, row-level security policies, booking date-conflict constraint, and `car-images` bucket.
2. In Authentication settings, enable email sign-in. If email confirmation is enabled, confirm new accounts before signing in.
3. Add the app's origin to Authentication > URL Configuration > Redirect URLs so password-reset links can return to the app with `?recovery=1`.
4. The project URL and publishable key are configured in `lib/supabase_config.dart`. The publishable key is intended for client apps; never use a service-role key in Flutter.
5. Run `flutter pub get`, then `flutter run -d chrome`.

The first account sign-in creates its sample fleet in that account's cloud data. Row-level security isolates each account's records. Existing Hive records from the local-only version are left on the device and are not uploaded automatically.

## Included features

- Supabase account registration, sign-in, remembered sessions, and email-based password recovery.
- Dashboard statistics, revenue history, recent bookings, popular vehicles, and recent activity.
- Fleet search, availability filter, add/edit/delete, availability toggles, and multiple gallery images per car.
- Rental catalog with fuel and price filters, car details, and a shopping cart with pickup/return dates and live pricing.
- Booking creation, editing, search, status filtering, cancellation, and date-overlap prevention enforced in the app and database.
- Customer directory and booking history.
- Dark appearance preference.

Sample fleet photos are bundled locally for offline use. Gallery photos are uploaded to the public `car-images` bucket; upload policies restrict writes to the authenticated account's folder.

Sample photo credits: Honda Civic by [Harrison Fitts](https://unsplash.com/@harrisonfitts), Tesla Model Y by [Michal Lauko](https://unsplash.com/@jingspiral), Toyota RAV4 by [Gino Marcelo Hernandez Sanchez](https://unsplash.com/@marcelosanchez), MINI Cooper by [Navin Shibu](https://unsplash.com/@navinshibu), and Ford Explorer by [Sven D](https://unsplash.com/@steven1302). Photos are from Unsplash.

Sample photo credits: Honda Civic by [Harrison Fitts](https://unsplash.com/@harrisonfitts), Tesla Model Y by [Michal Lauko](https://unsplash.com/@jingspiral), Toyota RAV4 by [Gino Marcelo Hernandez Sanchez](https://unsplash.com/@marcelosanchez), MINI Cooper by [Navin Shibu](https://unsplash.com/@navinshibu), and Ford Explorer by [Sven D](https://unsplash.com/@steven1302). Photos are from Unsplash.
