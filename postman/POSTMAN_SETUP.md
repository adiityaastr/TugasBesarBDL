# Setup Postman untuk Testing API

## 1. Import Collection

1. Buka Postman
2. Klik **Import** button
3. Pilih file `postman_collection.json`
4. Collection akan di-import dengan semua endpoints

## 2. Setup Environment

1. Klik **Environments** di sidebar kiri
2. Klik **+** untuk create new environment
3. Set variables:
   - `base_url` = `http://localhost:8000`
   - `token` = (akan diisi otomatis setelah login)
4. Save environment
5. Pilih environment yang baru dibuat

## 3. Testing Flow

### Step 1: Register User
1. Pilih request **Register User**
2. Klik **Send**
3. Response akan berisi user data

### Step 2: Login
1. Pilih request **Login**
2. Klik **Send**
3. Token akan otomatis disimpan ke environment variable `token`
4. Semua request berikutnya akan menggunakan token ini

### Step 3: Test Protected Endpoints
1. Pilih request apapun yang memerlukan authentication
2. Token akan otomatis digunakan dari environment variable
3. Klik **Send**

## 4. Manual Token Setup (Jika perlu)

Jika token tidak otomatis tersimpan:
1. Copy token dari login response
2. Buka **Environments**
3. Edit variable `token`
4. Paste token value
5. Save

## 5. Testing Endpoints

### Authentication Endpoints
- ✅ Register User
- ✅ Login
- ✅ Logout

### User Management
- ✅ Get All Users
- ✅ Get User by ID
- ✅ Update User
- ✅ Delete User

### Product Management
- ✅ Get All Products
- ✅ Get Product by ID
- ✅ Create Product
- ✅ Update Product
- ✅ Delete Product

### Transaction Management
- ✅ Get User Orders
- ✅ Get Order by ID
- ✅ Create Order
- ✅ Update Order Status
- ✅ Cancel Order

## 6. Troubleshooting

### Error: 401 Unauthorized
- Pastikan sudah login dan token tersimpan
- Check apakah token masih valid
- Login ulang jika perlu

### Error: 500 Internal Server Error
- Check database connection di `.env`
- Pastikan database sudah dibuat dan schema sudah di-import
- Check Laravel logs: `storage/logs/laravel.log`

### Error: Connection Refused
- Pastikan Laravel server running: `php artisan serve`
- Check apakah port 8000 sudah digunakan
- Coba restart server

## 7. Tips

1. **Use Collection Runner**: Untuk test semua endpoints sekaligus
2. **Save Responses**: Untuk dokumentasi
3. **Use Tests Tab**: Untuk automated testing
4. **Use Pre-request Scripts**: Untuk dynamic data

## 8. Example Test Scripts

### Auto-save token after login
Di **Tests** tab untuk Login request:
```javascript
if (pm.response.code === 200) {
    var jsonData = pm.response.json();
    pm.environment.set("token", jsonData.token);
}
```

### Check response status
Di **Tests** tab untuk semua requests:
```javascript
pm.test("Status code is 200", function () {
    pm.response.to.have.status(200);
});
```

