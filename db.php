<?php
declare(strict_types=1);

// PostgreSQL veritabanı bağlantı ayarları
$host   = 'localhost';
$port   = '5432';
$dbname = 'Proje'; 
$user   = 'postgres';
$pass   = '1234';

try {
    // PDO bağlantısı: hataları exception olarak fırlat ve sonuçları ilişkisel dizi olarak döndür
    $pdo = new PDO(
        "pgsql:host={$host};port={$port};dbname={$dbname}",
        $user,
        $pass,
        [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]
    );
} catch (PDOException $e) {
    // Bağlantı kurulamazsa istemciye JSON hata yanıtı döndür
    http_response_code(500);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode(['ok' => false, 'hata' => 'Veritabanına bağlanılamadı.'], JSON_UNESCAPED_UNICODE);
    exit;
}