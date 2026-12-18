# BB Car Rental

A Flutter car rental management app built with Material 3 and Provider. Hive stores accounts, sessions, cars, customers, bookings, and locally selected car photos on the current device. No external database, authentication provider, or backend API is used.

## Run the app

Run `flutter pub get`, then `flutter run -d chrome` (or launch it on a supported mobile or desktop target). The first registration creates a local account and seeds that account's fleet with the bundled sample cars.

## Local data and accounts

- Each account and its rental data are private to the current browser profile or device; data does not sync across devices or accounts.
- Passwords are stored as salted PBKDF2-HMAC-SHA256 hashes, never as plaintext. New passwords must be at least 8 characters and contain a letter and a number.
- “Remember me” stores the signed-in account locally. Turn it off to require sign-in again after closing the app.
- Password changes require the current password. Password reset by email is unavailable because accounts are entirely local. A forgotten password cannot be recovered.
- Fleet photos selected from the device are saved as image bytes in the local database. Bundled sample photos remain app assets.
- Clearing app/browser storage removes local accounts and data. There is no automatic cloud backup or migration of previously cloud-stored data.

## Included features

- Local account registration, sign-in, remembered sessions, and password changes.
- Dashboard statistics, revenue history, recent bookings, popular vehicles, and recent activity.
- Fleet search, availability filter, add/edit/delete, availability toggles, and multiple gallery images per car.
- Rental catalog with fuel and price filters, car details, and a shopping cart with pickup/return dates and live pricing.
- Booking creation, editing, search, status filtering, cancellation, and local date-overlap prevention.
- Customer directory and booking history.
- Dark appearance preference.

Sample fleet photos are bundled locally for offline use.

Sample photo credits: Honda Civic by [Harrison Fitts](https://unsplash.com/@harrisonfitts), Tesla Model Y by [Michal Lauko](https://unsplash.com/@jingspiral), Toyota RAV4 by [Gino Marcelo Hernandez Sanchez](https://unsplash.com/@marcelosanchez), MINI Cooper by [Navin Shibu](https://unsplash.com/@navinshibu), and Ford Explorer by [Sven D](https://unsplash.com/@steven1302). Photos are from Unsplash.

Sample photo credits: Honda Civic by [Harrison Fitts](https://unsplash.com/@harrisonfitts), Tesla Model Y by [Michal Lauko](https://unsplash.com/@jingspiral), Toyota RAV4 by [Gino Marcelo Hernandez Sanchez](https://unsplash.com/@marcelosanchez), MINI Cooper by [Navin Shibu](https://unsplash.com/@navinshibu), and Ford Explorer by [Sven D](https://unsplash.com/@steven1302). Photos are from Unsplash.
