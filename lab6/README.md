# ParcelTrack — лабораторна робота №6

Окрема програма, що продовжує лабораторну №5 (папка `../lab5` лишається без змін).

**Тема:** синхронізація даних із хмарним сховищем. Робота з файлами та медіа.

## Що зроблено

- **Cloud Firestore** (`cloud_firestore`):
  - `users/{uid}` — профіль (fullName, email, phone, photoUrl, createdAt, updatedAt);
  - `users/{uid}/parcels/{parcelId}` — посилки;
  - `users/{uid}/parcels/{parcelId}/history/{entryId}` — журнал змін статусу.
  - `FirestoreParcelsRepository` — синхронізація списку в реальному часі (`snapshots()`),
    створення через `batch`, редагування через транзакцію.
  - `FirestoreProfileRepository` — профіль користувача.
- **Cloud Storage for Firebase** (`firebase_storage`): `FirebaseFileStorageRepository`
  завантажує фото посилок (`users/{uid}/parcels/{id}/photo.jpg`) та аватари
  (`users/{uid}/avatar.jpg`) з індикатором прогресу.
- **image_picker**: фото з камери або галереї (`MediaPicker`).
- `CreateParcelBloc` / `UpdateParcelBloc` спершу вантажать фото у Storage, потім
  зберігають документ у Firestore; `ProfileBloc` — аватар.
- Правила доступу: [`firestore.rules`](firestore.rules), [`storage.rules`](storage.rules).

## Налаштування Firebase (один раз)

1. Firebase Console → **Firestore Database** → *Create database* (Production mode).
2. Firebase Console → **Storage** → *Get started* (потрібен тариф Blaze).
3. Скопіювати вміст `firestore.rules` і `storage.rules` у вкладки **Rules**
   або виконати в цій папці:

```powershell
firebase deploy --only firestore:rules,storage --project parceltrack-5e5a9
```

## Запуск

```powershell
cd lab6
.\run_android.ps1
```
