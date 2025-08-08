# Flutter Login Entegrasyonu

## Backend Entegrasyonu

Bu Flutter uygulaması, backend'deki `authController.js` ile entegre edilmiştir.

### API Detayları

- **Endpoint**: `POST http://localhost:5000/api/auth/login`
- **Parametreler**: 
  ```json
  {
    "email": "kullanici@email.com",
    "password": "kullanici_sifresi"
  }
  ```

### Başarılı Login Yanıtı
```json
{
  "token": "jwt_token_burada",
  "user": {
    "_id": "user_id",
    "name": "Kullanıcı Adı",
    "email": "kullanici@email.com",
    "role": "user",
    "isActive": true,
    "approved": true,
    "city": "Şehir",
    "profession": "Meslek",
    "experience": "Deneyim"
  }
}
```

### Hata Yanıtları
- **400**: Geçersiz email veya şifre
- **403**: 
  - `ACCOUNT_INACTIVE`: Hesap pasif
  - `ACCOUNT_NOT_APPROVED`: Hesap onaylanmamış
  - `LOGIN_RESTRICTED`: Giriş kısıtlaması
- **500**: Sunucu hatası

### Flutter Tarafında Yapılanlar

1. **AuthService**: HTTP istekleri için service sınıfı
2. **UserStorageService**: Kullanıcı bilgilerini hafızada saklama
3. **LoginPage**: Gelişmiş hata yönetimi ile login formu
4. **HomePage**: Giriş yapmış kullanıcı bilgilerini gösterme

### Kullanım

1. Backend'i başlatın: `cd backend && npm start`
2. Flutter uygulamasını çalıştırın: `flutter run -d chrome`
3. Login sayfasında email ve şifre ile giriş yapın
4. Başarılı girişte ana sayfaya yönlendirileceksiniz

### Önemli Notlar

- Backend kodunda herhangi bir değişiklik yapılmamıştır
- Backend'deki login fonksiyonunda mantık hatası mevcut (33. satır `isMatch` kontrolü)
- API istekleri localhost:5000'e yapılmaktadır
- Gerçek üretim ortamında URL'yi değiştirmeyi unutmayın
