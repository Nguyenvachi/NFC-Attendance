-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Máy chủ: 127.0.0.1
-- Thời gian đã tạo: Th1 06, 2026 lúc 09:33 AM
-- Phiên bản máy phục vụ: 10.4.32-MariaDB
-- Phiên bản PHP: 8.0.30

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Cơ sở dữ liệu: `attendance_db`
--

-- --------------------------------------------------------

--
-- Cấu trúc bảng cho bảng `attendances`
--

CREATE TABLE `attendances` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `shift_id` bigint(20) UNSIGNED NOT NULL,
  `check_in_time` datetime NOT NULL,
  `check_out_time` datetime DEFAULT NULL COMMENT 'Thời gian check-out (giờ ra) - tự động tính khi quẹt thẻ lần 2',
  `work_hours` decimal(5,2) DEFAULT NULL COMMENT 'Tổng số giờ làm việc = check_out_time - check_in_time',
  `device_info` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Đang đổ dữ liệu cho bảng `attendances`
--

INSERT INTO `attendances` (`id`, `user_id`, `shift_id`, `check_in_time`, `check_out_time`, `work_hours`, `device_info`, `created_at`, `updated_at`) VALUES
(1, 3, 3, '2025-12-30 13:36:43', NULL, NULL, 'Android Device', '2025-12-30 06:36:43', '2025-12-30 06:36:43'),
(2, 3, 3, '2025-12-30 20:47:58', NULL, NULL, 'Android Device', '2025-12-30 13:47:58', '2025-12-30 13:47:58'),
(3, 3, 3, '2025-12-30 21:01:28', NULL, NULL, 'Android Device', '2025-12-30 14:01:28', '2025-12-30 14:01:28'),
(5, 3, 9, '2025-12-31 00:24:56', NULL, NULL, 'Android', '2025-12-30 17:24:56', '2025-12-30 17:24:56'),
(6, 3, 9, '2025-12-31 00:25:24', NULL, NULL, 'Android', '2025-12-30 17:25:24', '2025-12-30 17:25:24'),
(7, 5, 10, '2025-12-31 09:37:36', NULL, NULL, 'Android', '2025-12-31 02:37:36', '2025-12-31 02:37:36'),
(8, 3, 3, '2026-01-05 18:46:45', NULL, NULL, 'Android', '2026-01-05 11:46:45', '2026-01-05 11:46:45'),
(9, 3, 3, '2026-01-05 18:46:59', NULL, NULL, 'Android', '2026-01-05 11:46:59', '2026-01-05 11:46:59'),
(10, 5, 1, '2026-01-01 08:00:00', '2026-01-01 17:00:00', 9.00, 'Demo Data - Test Payroll', '2026-01-05 11:49:59', '2026-01-05 11:49:59'),
(11, 5, 1, '2026-01-02 08:15:00', '2026-01-02 17:30:00', 9.25, 'Demo Data - Test Payroll', '2026-01-05 11:49:59', '2026-01-05 11:49:59'),
(12, 5, 1, '2026-01-03 08:00:00', '2026-01-03 17:00:00', 9.00, 'Demo Data - Test Payroll', '2026-01-05 11:49:59', '2026-01-05 11:49:59'),
(13, 5, 1, '2026-01-04 08:30:00', '2026-01-04 17:15:00', 8.75, 'Demo Data - Test Payroll', '2026-01-05 11:49:59', '2026-01-05 11:49:59'),
(14, 5, 1, '2026-01-05 08:00:00', '2026-01-05 17:00:00', 9.00, 'Demo Data - Test Payroll', '2026-01-05 11:49:59', '2026-01-05 11:49:59'),
(17, 3, 1, '2026-01-06 13:16:57', NULL, NULL, 'Kiosk NFC Terminal - 172.20.10.3', '2026-01-06 06:16:57', '2026-01-06 06:16:57'),
(19, 10, 13, '2026-01-06 15:13:05', '2026-01-06 15:14:46', 0.02, 'Android', '2026-01-06 08:13:05', '2026-01-06 08:14:46');

-- --------------------------------------------------------

--
-- Cấu trúc bảng cho bảng `attendance_proofs`
--

CREATE TABLE `attendance_proofs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `attendance_id` bigint(20) UNSIGNED DEFAULT NULL,
  `method` varchar(50) NOT NULL,
  `action` varchar(50) NOT NULL,
  `captured_at` timestamp NULL DEFAULT NULL,
  `image_path` varchar(255) NOT NULL,
  `meta` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`meta`)),
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Đang đổ dữ liệu cho bảng `attendance_proofs`
--

INSERT INTO `attendance_proofs` (`id`, `user_id`, `attendance_id`, `method`, `action`, `captured_at`, `image_path`, `meta`, `created_at`, `updated_at`) VALUES
(1, NULL, NULL, 'qr', 'check_in', '2026-01-06 06:33:08', 'attendance_proofs/2026-01-06/9L6H19UITXxCWZh5CanpkWo4gP2NNzrEwFMQ9KPu.jpg', '{\"source\":\"qr_scanner_screen\",\"shift_name\":\"Nay\",\"time\":\"13:33\"}', '2026-01-06 06:33:08', '2026-01-06 06:33:08'),
(2, NULL, NULL, 'nfc', 'check_out', '2026-01-06 06:35:46', 'attendance_proofs/2026-01-06/8jS6sN2A0TsK1gkEb2g9VAiuEn7U8FUitoLv8KCd.jpg', '{\"user_name\":\"2796_Nguy\\u1ec5n Duy T\\u00e0i\",\"source\":\"kiosk_screen\"}', '2026-01-06 06:35:46', '2026-01-06 06:35:46'),
(3, 10, 19, 'qr', 'check_in', '2026-01-06 08:13:07', 'attendance_proofs/2026-01-06/UhAq3AEEjjp03xOh1J8DzrYYO2aAbxPuUQlxBVs9.jpg', '{\"source\":\"qr_scanner_screen\",\"user_id\":10,\"attendance_id\":19,\"shift_name\":\"Demoquay\",\"time\":\"15:13\"}', '2026-01-06 08:13:07', '2026-01-06 08:13:07'),
(4, 10, 19, 'nfc', 'check_out', '2026-01-06 08:14:47', 'attendance_proofs/2026-01-06/L6fUOYuvUyui2vSKbEuMLui5xoZ9PlgAqdp53GB1.jpg', '{\"user_id\":10,\"user_name\":\"2796_Nguy\\u1ec5n Duy T\\u00e0i\",\"attendance_id\":19,\"source\":\"kiosk_screen\"}', '2026-01-06 08:14:47', '2026-01-06 08:14:47');

-- --------------------------------------------------------

--
-- Cấu trúc bảng cho bảng `failed_jobs`
--

CREATE TABLE `failed_jobs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `uuid` varchar(255) NOT NULL,
  `connection` text NOT NULL,
  `queue` text NOT NULL,
  `payload` longtext NOT NULL,
  `exception` longtext NOT NULL,
  `failed_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Cấu trúc bảng cho bảng `leave_requests`
--

CREATE TABLE `leave_requests` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `type` enum('leave','late','early') NOT NULL COMMENT 'Loại: Nghỉ phép, Đi muộn, Về sớm',
  `reason` text NOT NULL,
  `start_date` date NOT NULL,
  `end_date` date DEFAULT NULL,
  `status` enum('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  `approved_by` bigint(20) UNSIGNED DEFAULT NULL,
  `admin_note` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Đang đổ dữ liệu cho bảng `leave_requests`
--

INSERT INTO `leave_requests` (`id`, `user_id`, `type`, `reason`, `start_date`, `end_date`, `status`, `approved_by`, `admin_note`, `created_at`, `updated_at`) VALUES
(1, 3, 'leave', 'Mắc ỉa', '2025-12-30', '2025-12-31', 'approved', 2, 'NGU', '2025-12-30 16:45:03', '2025-12-30 16:46:11'),
(2, 3, 'late', 'ỉa', '2026-01-06', '2026-01-06', 'rejected', 1, NULL, '2026-01-05 19:55:58', '2026-01-06 02:38:12');

-- --------------------------------------------------------

--
-- Cấu trúc bảng cho bảng `migrations`
--

CREATE TABLE `migrations` (
  `id` int(10) UNSIGNED NOT NULL,
  `migration` varchar(255) NOT NULL,
  `batch` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Đang đổ dữ liệu cho bảng `migrations`
--

INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES
(1, '2014_10_12_000000_create_users_table', 1),
(2, '2014_10_12_100000_create_password_resets_table', 1),
(3, '2019_08_19_000000_create_failed_jobs_table', 1),
(4, '2019_12_14_000001_create_personal_access_tokens_table', 1),
(5, '2025_12_30_115533_add_role_phone_to_users_table', 2),
(6, '2025_12_30_115603_create_shifts_table', 2),
(7, '2025_12_30_115655_create_attendances_table', 2),
(8, '2025_12_30_225410_add_gps_to_shifts_table', 3),
(9, '2025_12_30_225542_create_leave_requests_table', 3),
(10, '2025_12_31_081717_add_google2fa_secret_to_users_table', 4),
(11, '2025_12_31_090224_add_google_id_to_users_table', 5),
(12, '2026_01_05_000001_add_nfc_hourly_rate_to_users_table', 6),
(13, '2026_01_05_000002_add_checkout_workhours_to_attendances_table', 6),
(14, '2026_01_06_000001_add_status_and_nfc_token_to_users_table', 7),
(15, '2026_01_06_000002_add_biometric_to_users_table', 8),
(16, '2026_01_06_000003_create_attendance_proofs_table', 9);

-- --------------------------------------------------------

--
-- Cấu trúc bảng cho bảng `password_resets`
--

CREATE TABLE `password_resets` (
  `email` varchar(255) NOT NULL,
  `token` varchar(255) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Cấu trúc bảng cho bảng `personal_access_tokens`
--

CREATE TABLE `personal_access_tokens` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `tokenable_type` varchar(255) NOT NULL,
  `tokenable_id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(255) NOT NULL,
  `token` varchar(64) NOT NULL,
  `abilities` text DEFAULT NULL,
  `last_used_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Đang đổ dữ liệu cho bảng `personal_access_tokens`
--

INSERT INTO `personal_access_tokens` (`id`, `tokenable_type`, `tokenable_id`, `name`, `token`, `abilities`, `last_used_at`, `expires_at`, `created_at`, `updated_at`) VALUES
(1, 'App\\Models\\User', 1, 'auth_token', 'ef5878db54b85678bc1fcd8a0de5b7205c08e84f5e402872cbe57d9706948da1', '[\"*\"]', '2025-12-30 06:06:48', NULL, '2025-12-30 06:02:55', '2025-12-30 06:06:48'),
(2, 'App\\Models\\User', 2, 'auth_token', 'dc5cba214cae102e4be728ffb5b3a38a4e4e419d460b5f3b47cc0dbb3d55c343', '[\"*\"]', '2025-12-30 06:12:18', NULL, '2025-12-30 06:08:14', '2025-12-30 06:12:18'),
(3, 'App\\Models\\User', 1, 'auth_token', '7ed165e5642714b8ab3cd63f561cac1ecd7067db5621438d7d3b30fda5ca64c5', '[\"*\"]', '2025-12-30 06:17:33', NULL, '2025-12-30 06:17:32', '2025-12-30 06:17:33'),
(4, 'App\\Models\\User', 2, 'auth_token', 'b4681ae6d160867a3cd152be2f5fce04dea7f2f9b0ea7f495ac844ae3084e564', '[\"*\"]', '2025-12-30 06:33:09', NULL, '2025-12-30 06:17:50', '2025-12-30 06:33:09'),
(5, 'App\\Models\\User', 2, 'auth_token', '04378e2266b21f9472486ba2c19602878d0da41cb4c30d71965ea6701bb2802f', '[\"*\"]', '2025-12-30 06:34:22', NULL, '2025-12-30 06:34:09', '2025-12-30 06:34:22'),
(6, 'App\\Models\\User', 2, 'auth_token', '7db5c3d594ba73727427768847228f4b29292948e615148b725824844213d3d9', '[\"*\"]', '2025-12-30 06:35:33', NULL, '2025-12-30 06:34:57', '2025-12-30 06:35:33'),
(7, 'App\\Models\\User', 3, 'auth_token', 'd0b43324db1a26081aa43c558ff44054acc7a7bb746c8178c979d4966b213734', '[\"*\"]', '2025-12-30 06:36:43', NULL, '2025-12-30 06:36:17', '2025-12-30 06:36:43'),
(8, 'App\\Models\\User', 1, 'auth_token', 'e8f96f5d0e9f8c197db1c11cbb861f99b37d5206a8c4cb1708a6b6f2fe0991be', '[\"*\"]', '2025-12-30 06:40:07', NULL, '2025-12-30 06:40:06', '2025-12-30 06:40:07'),
(9, 'App\\Models\\User', 3, 'auth_token', 'acee263a930ff7760b13cf4b100f062bc2610c2bb26aa1898543c73f3eb5bd35', '[\"*\"]', '2025-12-30 13:47:58', NULL, '2025-12-30 13:47:40', '2025-12-30 13:47:58'),
(10, 'App\\Models\\User', 3, 'auth_token', '8425ed388a19e5fb9d47707cab52376d1d160b324cd08dfecbdbf0ab12196609', '[\"*\"]', '2025-12-30 14:01:28', NULL, '2025-12-30 14:01:06', '2025-12-30 14:01:28'),
(11, 'App\\Models\\User', 2, 'auth_token', '6e048ed64356fd44b4f73f066446d2b2f1dc9d3b36f2c8ab8428cac747177aa2', '[\"*\"]', '2025-12-30 14:01:56', NULL, '2025-12-30 14:01:55', '2025-12-30 14:01:56'),
(12, 'App\\Models\\User', 2, 'auth_token', '18422e0b6d40a300bb81f376d893d42c33268074a2b5049c52e6762554548fbb', '[\"*\"]', '2025-12-30 16:38:02', NULL, '2025-12-30 16:36:28', '2025-12-30 16:38:02'),
(13, 'App\\Models\\User', 1, 'auth_token', 'a1425c6b8b2e4b0e6f6b42827a9e53d0d1fcdc6f94fade9fd4c8260da8abf6f5', '[\"*\"]', '2025-12-30 16:38:06', NULL, '2025-12-30 16:38:05', '2025-12-30 16:38:06'),
(14, 'App\\Models\\User', 2, 'auth_token', '80a5b7994a162506296fa1b5a7fdcb7c2485bc029311b361d95d61b02cb31acc', '[\"*\"]', '2025-12-30 16:41:30', NULL, '2025-12-30 16:39:46', '2025-12-30 16:41:30'),
(15, 'App\\Models\\User', 3, 'auth_token', '26e698c20a0e80ea3bb5ee40c361f22a0f800f1a4ee48fdc85ce597688ba840f', '[\"*\"]', '2025-12-30 16:45:27', NULL, '2025-12-30 16:41:38', '2025-12-30 16:45:27'),
(16, 'App\\Models\\User', 1, 'auth_token', '86f684f643cdf2ce0ed2fd5e5b3b1870540deddd4103306cc8834f48b3b85ff8', '[\"*\"]', '2025-12-30 16:45:44', NULL, '2025-12-30 16:45:44', '2025-12-30 16:45:44'),
(17, 'App\\Models\\User', 2, 'auth_token', 'bc05e3ff20253d47c6283a9e6e13506d9fef6f1e70518602f5d3f576dafe9eac', '[\"*\"]', '2025-12-30 16:46:21', NULL, '2025-12-30 16:45:56', '2025-12-30 16:46:21'),
(18, 'App\\Models\\User', 3, 'auth_token', 'c988c868763af8e7ca29fa6a5f62dbabf4d38643fecc35e8083914d8df8f3c89', '[\"*\"]', '2025-12-30 16:46:54', NULL, '2025-12-30 16:46:35', '2025-12-30 16:46:54'),
(19, 'App\\Models\\User', 2, 'auth_token', '3a9a0a6efbcdffe29a6ed68fbb8218a6f44e71601dd2b94a6cd1be00e37d57ed', '[\"*\"]', '2025-12-30 16:50:52', NULL, '2025-12-30 16:49:07', '2025-12-30 16:50:52'),
(20, 'App\\Models\\User', 3, 'auth_token', '41bcb505eca67f268c8cf9b7190cef4bc3da940b6ab4d47db2fda2a5a006ee77', '[\"*\"]', '2025-12-30 16:57:21', NULL, '2025-12-30 16:51:09', '2025-12-30 16:57:21'),
(21, 'App\\Models\\User', 2, 'auth_token', '15780c10d9f452d7e3b99e830706aded36f5f6e3d45a583fe16406b4e37c705b', '[\"*\"]', '2025-12-30 17:00:00', NULL, '2025-12-30 16:59:49', '2025-12-30 17:00:00'),
(22, 'App\\Models\\User', 1, 'auth_token', 'd41a42a131f0d798d1619507ab41b22c602b1804c9e300bbe5b1b90cf36b6987', '[\"*\"]', '2025-12-30 17:02:55', NULL, '2025-12-30 17:00:21', '2025-12-30 17:02:55'),
(23, 'App\\Models\\User', 1, 'auth_token', '4d7e917a5897afc9e205ed3559adc5d795ac58db9e75373c7cf82bec1bed3fc7', '[\"*\"]', '2025-12-30 17:16:38', NULL, '2025-12-30 17:15:40', '2025-12-30 17:16:38'),
(24, 'App\\Models\\User', 2, 'auth_token', 'bca05385c2f36239381ed9d0adba140bece2109dbdebb982fcd74e63ef4054f2', '[\"*\"]', '2025-12-30 17:19:05', NULL, '2025-12-30 17:17:16', '2025-12-30 17:19:05'),
(25, 'App\\Models\\User', 1, 'auth_token', 'f91409c53ed453c97d53a990d49c19f9dcbc0329de267823152889a68e1e96c4', '[\"*\"]', '2025-12-30 17:19:09', NULL, '2025-12-30 17:19:08', '2025-12-30 17:19:09'),
(26, 'App\\Models\\User', 3, 'auth_token', '85b3c0a90b702cebc5c5b6e1961f1ab98fd4f2e8c604a3d378729e32d7dddc8a', '[\"*\"]', '2025-12-30 17:25:31', NULL, '2025-12-30 17:19:16', '2025-12-30 17:25:31'),
(27, 'App\\Models\\User', 1, 'auth_token', '12282ab69ec61507292cdf8d82780657cba871ae79e58ee9ec3d4786b10db568', '[\"*\"]', '2025-12-30 17:28:55', NULL, '2025-12-30 17:28:55', '2025-12-30 17:28:55'),
(28, 'App\\Models\\User', 1, 'auth_token', 'ddae0a65f1a6f8dab6b2b8cd5c7688b6a9fe5d619ef4d06dbca39673a37377f9', '[\"*\"]', '2025-12-30 17:32:13', NULL, '2025-12-30 17:32:13', '2025-12-30 17:32:13'),
(29, 'App\\Models\\User', 2, 'auth_token', '8f9a8e8138932eed7ce1b812fd1bca05dd10bf035eb8f75554932d2cf88e5230', '[\"*\"]', '2025-12-30 17:32:34', NULL, '2025-12-30 17:32:30', '2025-12-30 17:32:34'),
(30, 'App\\Models\\User', 1, 'auth_token', 'e691af80792fc91c89332e202d888b6895b477b9fca047c7430dd5ab9fd0c792', '[\"*\"]', '2025-12-30 17:33:08', NULL, '2025-12-30 17:33:06', '2025-12-30 17:33:08'),
(31, 'App\\Models\\User', 3, 'auth_token', '2f8daa1e6575670bb3000ad902fcb14f31ca9d03f1df6438377dc3493ed0b8ec', '[\"*\"]', '2025-12-30 17:33:20', NULL, '2025-12-30 17:33:17', '2025-12-30 17:33:20'),
(32, 'App\\Models\\User', 1, 'auth_token', '31718d4ac16115f2f0208c4ba5853db3d2970bbe7d8b46d284975dc214e1a1fe', '[\"*\"]', '2025-12-30 17:55:45', NULL, '2025-12-30 17:36:00', '2025-12-30 17:55:45'),
(33, 'App\\Models\\User', 2, 'auth_token', '747a3558e31e0615fc74ae810df18aa6d6eda4bcad772731534cb61fdb1fb3bc', '[\"*\"]', '2025-12-30 17:56:12', NULL, '2025-12-30 17:56:02', '2025-12-30 17:56:12'),
(34, 'App\\Models\\User', 3, 'auth_token', '29d6c8501ce89d760b8105f63676dc96ad7918c8049b9e9569f33000593184a9', '[\"*\"]', '2025-12-30 17:56:23', NULL, '2025-12-30 17:56:20', '2025-12-30 17:56:23'),
(35, 'App\\Models\\User', 1, 'auth_token', '888c152a5296396c0c373f57f37faf5bda8b638270c67488e8653d568c7e2211', '[\"*\"]', '2025-12-30 17:59:44', NULL, '2025-12-30 17:59:43', '2025-12-30 17:59:44'),
(36, 'App\\Models\\User', 1, 'auth_token', 'c199e15020c598819fb9c6c58a42ce2770f83aaa0667de9e11c32e78edd8946b', '[\"*\"]', '2025-12-31 01:38:34', NULL, '2025-12-31 01:37:35', '2025-12-31 01:38:34'),
(37, 'App\\Models\\User', 1, 'auth_token', 'f20eb7127357710faef6e6a521a124a3c319f77e7f0301ac4c6e1ee6ab3f9ee5', '[\"*\"]', '2025-12-31 01:39:10', NULL, '2025-12-31 01:39:07', '2025-12-31 01:39:10'),
(38, 'App\\Models\\User', 2, 'auth_token', 'fd619f3a17c62632789487eb656921124586d516d97dfbd36ea684bca27c13eb', '[\"*\"]', '2025-12-31 01:39:59', NULL, '2025-12-31 01:39:21', '2025-12-31 01:39:59'),
(39, 'App\\Models\\User', 2, 'auth_token', '33c3ccca4163f76d5d1437bef3d07e584099ffbc8aa6dc7f15289088d092096a', '[\"*\"]', '2025-12-31 01:40:27', NULL, '2025-12-31 01:40:26', '2025-12-31 01:40:27'),
(40, 'App\\Models\\User', 5, 'auth_token', '339722225cbac2db7090782961d81ae3d8068d2fee4a8b37cc64116cf3c8fa4c', '[\"*\"]', '2025-12-31 02:27:10', NULL, '2025-12-31 02:27:03', '2025-12-31 02:27:10'),
(41, 'App\\Models\\User', 1, 'auth_token', '68199cbe468148e4f07d07da38653f167f4a4e84e1bff75514d2a11b3e5d5957', '[\"*\"]', '2025-12-31 02:27:36', NULL, '2025-12-31 02:27:35', '2025-12-31 02:27:36'),
(42, 'App\\Models\\User', 5, 'auth_token', 'cf947f6e375222db03d506a9358c11c45cb5b523cd3e18efb4e70b388282ff5d', '[\"*\"]', '2025-12-31 02:35:43', NULL, '2025-12-31 02:35:10', '2025-12-31 02:35:43'),
(43, 'App\\Models\\User', 1, 'auth_token', '36dd4d75e19a216548753a2684885944edccdad05eba20b9b550185c9b7c1a62', '[\"*\"]', '2025-12-31 02:36:55', NULL, '2025-12-31 02:36:11', '2025-12-31 02:36:55'),
(44, 'App\\Models\\User', 5, 'auth_token', 'ecac91ba5eed3247c9a537d750d6e555640a743d1efd503e138a59c301af4810', '[\"*\"]', '2025-12-31 02:37:36', NULL, '2025-12-31 02:37:13', '2025-12-31 02:37:36'),
(45, 'App\\Models\\User', 1, 'auth_token', '60f7526d1bb2a083cd01f68adfe952f188270ef04f66f641ac03f9712c48843c', '[\"*\"]', '2025-12-31 02:49:58', NULL, '2025-12-31 02:40:44', '2025-12-31 02:49:58'),
(46, 'App\\Models\\User', 1, 'auth_token', '031952d10876092487d4195228b63e4cfc92a216557a24b541ff7f23e220effd', '[\"*\"]', '2026-01-05 06:35:05', NULL, '2026-01-05 06:32:50', '2026-01-05 06:35:05'),
(47, 'App\\Models\\User', 2, 'auth_token', '173b64ff2ad408bd4bc6324623b5d11e67fb6d2d0d7b8bc615992c221e0b99b8', '[\"*\"]', '2026-01-05 06:36:44', NULL, '2026-01-05 06:35:46', '2026-01-05 06:36:44'),
(48, 'App\\Models\\User', 3, 'auth_token', 'fe5b35494fe83960d816dd082859a168dce9c292f2268b24eb1a7e8c4dea8c02', '[\"*\"]', '2026-01-05 06:37:08', NULL, '2026-01-05 06:36:55', '2026-01-05 06:37:08'),
(49, 'App\\Models\\User', 1, 'auth_token', '03b6d13620ace07f9a31a293daab850c73a223621088c2663058045f7a2cff6f', '[\"*\"]', '2026-01-05 06:44:16', NULL, '2026-01-05 06:43:10', '2026-01-05 06:44:16'),
(50, 'App\\Models\\User', 1, 'auth_token', '9b37ab2364a92643a4434275c7cfa5eba4d6c5fe1720119a27b26587d3b5ec6b', '[\"*\"]', '2026-01-05 06:46:14', NULL, '2026-01-05 06:45:56', '2026-01-05 06:46:14'),
(51, 'App\\Models\\User', 2, 'auth_token', '1de15481b14e81dcf5d9785e383646dbb2a663f85065c91ffa76a5e1eedfade4', '[\"*\"]', '2026-01-05 06:47:09', NULL, '2026-01-05 06:46:51', '2026-01-05 06:47:09'),
(52, 'App\\Models\\User', 3, 'auth_token', '5d6c3602ddf7c9162843bde2d8fb28704cbe9afef35a1a9a19b2e32b8004b825', '[\"*\"]', '2026-01-05 06:47:38', NULL, '2026-01-05 06:47:22', '2026-01-05 06:47:38'),
(53, 'App\\Models\\User', 3, 'auth_token', 'abe63b3f601f925251362c52965ecb5bbff69eea5104a7f417282fd91f78629a', '[\"*\"]', '2026-01-05 06:49:53', NULL, '2026-01-05 06:49:19', '2026-01-05 06:49:53'),
(54, 'App\\Models\\User', 1, 'auth_token', 'f38a0ba22ca8e1582137ca03bf4383250d343af9c0a9f83ec786d795e6463bc4', '[\"*\"]', '2026-01-05 10:49:58', NULL, '2026-01-05 10:49:29', '2026-01-05 10:49:58'),
(55, 'App\\Models\\User', 2, 'auth_token', 'bd7c56140d871fe96cf6052ddee06fbc39d0bb4902b5fbee8e57cf11766b1918', '[\"*\"]', '2026-01-05 10:51:44', NULL, '2026-01-05 10:51:25', '2026-01-05 10:51:44'),
(56, 'App\\Models\\User', 6, 'auth_token', '5d79bacb0f3880c4b9d57c968b9a4a9603883f7a1613a5ee84f1a1a7367890d8', '[\"*\"]', '2026-01-05 10:52:11', NULL, '2026-01-05 10:52:02', '2026-01-05 10:52:11'),
(57, 'App\\Models\\User', 6, 'auth_token', '5a55fc5161af52f602ecf502466bc85ac82f7f10bd33440975627cc08ea44787', '[\"*\"]', NULL, NULL, '2026-01-05 10:52:38', '2026-01-05 10:52:38'),
(58, 'App\\Models\\User', 1, 'auth_token', 'e54abedae8fface5f318350a4722962bc4782d6f1dc40f609057fc4e243bb3f4', '[\"*\"]', '2026-01-06 02:33:23', NULL, '2026-01-05 10:52:44', '2026-01-06 02:33:23'),
(59, 'App\\Models\\User', 1, 'auth_token', 'abda8cc06a346987157809cde4c84a2a837cc9f5f25015d1056e75594b0fcb6c', '[\"*\"]', '2026-01-05 11:16:40', NULL, '2026-01-05 11:07:29', '2026-01-05 11:16:40'),
(60, 'App\\Models\\User', 1, 'auth_token', '478f521dbedd4d7db6604cc4127e1b14ee37d7641d68fbafc43e3d9e9a66007b', '[\"*\"]', '2026-01-05 11:31:36', NULL, '2026-01-05 11:16:44', '2026-01-05 11:31:36'),
(61, 'App\\Models\\User', 1, 'auth_token', '06152076a9d9f934c3beed18ab38e312d65b2d610926f09d244a9def273ec32d', '[\"*\"]', '2026-01-05 11:44:01', NULL, '2026-01-05 11:34:24', '2026-01-05 11:44:01'),
(62, 'App\\Models\\User', 3, 'auth_token', 'c11976ca8876fafb1079be0b4ab6acd02af68a655efb4fa63c2e773f8a4f0644', '[\"*\"]', '2026-01-05 11:47:20', NULL, '2026-01-05 11:46:33', '2026-01-05 11:47:20'),
(63, 'App\\Models\\User', 1, 'auth_token', '94e604b73fa06ccf861a9a61e2b5dbaf37356cd3c8f2ed7b19c7998bf4cf6f4a', '[\"*\"]', '2026-01-05 19:49:55', NULL, '2026-01-05 11:47:24', '2026-01-05 19:49:55'),
(64, 'App\\Models\\User', 1, 'auth_token', '825b040bc56ae5b01bd03ebab66182d51c98006070a5e6bd4fc5e43b6f699ef2', '[\"*\"]', '2026-01-05 16:53:07', NULL, '2026-01-05 16:31:37', '2026-01-05 16:53:07'),
(65, 'App\\Models\\User', 1, 'auth_token', 'e320c92d5f0a5a80d4b038b49aed4dee96183dfdf029799707a023f68d2868c7', '[\"*\"]', '2026-01-05 19:52:52', NULL, '2026-01-05 19:50:06', '2026-01-05 19:52:52'),
(66, 'App\\Models\\User', 2, 'auth_token', '91567b09ca23303f7fcf1dc8d6e8906547054c0232dddde9bea4079dd2d053b4', '[\"*\"]', '2026-01-05 19:55:08', NULL, '2026-01-05 19:54:57', '2026-01-05 19:55:08'),
(67, 'App\\Models\\User', 3, 'auth_token', 'c9711c40935ab53113fd91eced0854cfcadb7a07cacb93a242ef5733e0632af2', '[\"*\"]', '2026-01-05 19:57:18', NULL, '2026-01-05 19:55:31', '2026-01-05 19:57:18'),
(68, 'App\\Models\\User', 1, 'auth_token', '4e5bd1f5806439a76f56ff06f9d05e018b7386aa51694db5f698f942a29b58b3', '[\"*\"]', '2026-01-05 19:57:48', NULL, '2026-01-05 19:57:33', '2026-01-05 19:57:48'),
(69, 'App\\Models\\User', 1, 'auth_token', 'c370f0e295ca1df222b089a93f7593beef9e2c1adf6682e4590f7ec81333a9c4', '[\"*\"]', '2026-01-06 03:27:35', NULL, '2026-01-05 19:58:59', '2026-01-06 03:27:35'),
(70, 'App\\Models\\User', 3, 'auth_token', 'ce465797f7afbd04532d12bcc098f909dece481d1c1e6c11081ea9561538a8bf', '[\"*\"]', '2026-01-06 02:35:11', NULL, '2026-01-06 02:33:49', '2026-01-06 02:35:11'),
(71, 'App\\Models\\User', 1, 'auth_token', '40e351a46aa0b21d5900b100be845f8c91aa94420e795863aaee6c53e6482fca', '[\"*\"]', '2026-01-06 02:35:27', NULL, '2026-01-06 02:35:18', '2026-01-06 02:35:27'),
(72, 'App\\Models\\User', 1, 'auth_token', '2fb18059b49456640edc4a800d4251eb48f9c52e7d5af764ddfcb85001abe41f', '[\"*\"]', '2026-01-06 02:35:49', NULL, '2026-01-06 02:35:31', '2026-01-06 02:35:49'),
(73, 'App\\Models\\User', 1, 'auth_token', 'a3b9abb0fa929e6db2d970d48c8f3af7d57faf8bccb872afd3320484b9675ee3', '[\"*\"]', '2026-01-06 02:36:30', NULL, '2026-01-06 02:36:17', '2026-01-06 02:36:30'),
(74, 'App\\Models\\User', 1, 'auth_token', 'd5495b1409c2626486039a6d6de053524b62eb04adb54552d86144ed4eccb866', '[\"*\"]', '2026-01-06 02:38:41', NULL, '2026-01-06 02:37:58', '2026-01-06 02:38:41'),
(75, 'App\\Models\\User', 2, 'auth_token', '5906421d85ff6e06334c892c288927362f442db995b91dc00a9f5846650e3073', '[\"*\"]', '2026-01-06 02:38:56', NULL, '2026-01-06 02:38:52', '2026-01-06 02:38:56'),
(76, 'App\\Models\\User', 3, 'auth_token', '6ec8bc55622c96dd0ac7802428da89c178f35517b5e8a52d5807ccd93092eee2', '[\"*\"]', '2026-01-06 02:39:41', NULL, '2026-01-06 02:39:15', '2026-01-06 02:39:41'),
(77, 'App\\Models\\User', 1, 'auth_token', '3fb423f968bdd13061c0c4f050a38d9129326e37c7c239671797cdc35a389d6e', '[\"*\"]', '2026-01-06 02:40:01', NULL, '2026-01-06 02:39:56', '2026-01-06 02:40:01'),
(78, 'App\\Models\\User', 1, 'auth_token', 'c0acd1081b0e95f57a73e9dc26e820702e3b4f05b6ebfa61f579bf3730c9a458', '[\"*\"]', '2026-01-06 04:41:45', NULL, '2026-01-06 02:41:06', '2026-01-06 04:41:45'),
(79, 'App\\Models\\User', 1, 'auth_token', 'ce3abb0430dba99d81ddd9a2b16b667217c6561273131ab276fef983390f7e6b', '[\"*\"]', '2026-01-06 04:28:53', NULL, '2026-01-06 03:40:09', '2026-01-06 04:28:53'),
(80, 'App\\Models\\User', 2, 'auth_token', 'f6988343882d7ddd58213308c99e2f5eb4f8e7368657b31e8faf4927a0551ed6', '[\"*\"]', '2026-01-06 04:29:15', NULL, '2026-01-06 04:29:11', '2026-01-06 04:29:15'),
(81, 'App\\Models\\User', 3, 'auth_token', 'dc55e1ed98d2090833431a977500a514105c27e6ba0888c14562057831ab69b3', '[\"*\"]', '2026-01-06 04:29:37', NULL, '2026-01-06 04:29:24', '2026-01-06 04:29:37'),
(82, 'App\\Models\\User', 1, 'auth_token', '034cabae1b9cb92f39ef8918b47fd67e518d80add33aedb9680275ec46414f42', '[\"*\"]', '2026-01-06 04:29:53', NULL, '2026-01-06 04:29:49', '2026-01-06 04:29:53'),
(83, 'App\\Models\\User', 5, 'auth_token', 'c0d4c8b93c45e0d12a72c1fc3b5e8e4d795b4665c67f8f41acac85ead043e75e', '[\"*\"]', '2026-01-06 04:31:56', NULL, '2026-01-06 04:31:52', '2026-01-06 04:31:56'),
(84, 'App\\Models\\User', 1, 'auth_token', '5fc5adaea586a7e10d1e58055994ff299af9bd985d9068b0fbafba160d07db56', '[\"*\"]', '2026-01-06 04:38:46', NULL, '2026-01-06 04:33:49', '2026-01-06 04:38:46'),
(85, 'App\\Models\\User', 6, 'auth_token', 'bdca84205928e911e5a416f4f7596d5b561c96dd4eaf535cd2b16fc1ff64c452', '[\"*\"]', '2026-01-06 04:42:12', NULL, '2026-01-06 04:41:56', '2026-01-06 04:42:12'),
(86, 'App\\Models\\User', 1, 'auth_token', '2b56f8fc1aed6c44b47662f80277d8c85fb6e71eaa84feba1ab6a56a3d41263b', '[\"*\"]', '2026-01-06 04:45:41', NULL, '2026-01-06 04:44:25', '2026-01-06 04:45:41'),
(87, 'App\\Models\\User', 6, 'auth_token', '84a4d542cc0426fc6bfe2adf12ab113d726bdfe9062fe99db0c8b4f8a138be43', '[\"*\"]', '2026-01-06 04:46:13', NULL, '2026-01-06 04:45:46', '2026-01-06 04:46:13'),
(88, 'App\\Models\\User', 1, 'auth_token', '78e3335b81a3432c6933d2470dfdfdfdd90502b3c8833e06bd86f17b7496033c', '[\"*\"]', '2026-01-06 04:46:35', NULL, '2026-01-06 04:46:33', '2026-01-06 04:46:35'),
(89, 'App\\Models\\User', 6, 'auth_token', '0b3e03acc634df8f9f05de61b56764a639e219fafef0bf73a8d9214c530cc2d7', '[\"*\"]', '2026-01-06 04:47:08', NULL, '2026-01-06 04:46:48', '2026-01-06 04:47:08'),
(90, 'App\\Models\\User', 1, 'auth_token', 'b0f7bc8146f297d21a194de3880505890286826f9053551e0188ee36cdb3b7e1', '[\"*\"]', '2026-01-06 04:49:56', NULL, '2026-01-06 04:47:56', '2026-01-06 04:49:56'),
(91, 'App\\Models\\User', 6, 'auth_token', 'a05031dc599b474b4ced5ed981cdb35eae0dcda67b7454f22dba84d525b0a086', '[\"*\"]', '2026-01-06 04:51:04', NULL, '2026-01-06 04:50:12', '2026-01-06 04:51:04'),
(92, 'App\\Models\\User', 1, 'auth_token', '9fc044b95c9872e252a04fccbcc88f5c120a864f43dff351cc04b1e622fdff69', '[\"*\"]', '2026-01-06 06:16:30', NULL, '2026-01-06 04:51:51', '2026-01-06 06:16:30'),
(93, 'App\\Models\\User', 1, 'auth_token', 'b084e8b01f7dec1182611f862b3ad892662a861b0b41ac597269890fbf897888', '[\"*\"]', '2026-01-06 06:28:52', NULL, '2026-01-06 06:17:09', '2026-01-06 06:28:52'),
(94, 'App\\Models\\User', 6, 'auth_token', 'f69ff03299d0daa55beedb67c7ed4743c4d4b796ad151069cad91787a7e927d1', '[\"*\"]', NULL, NULL, '2026-01-06 06:28:56', '2026-01-06 06:28:56'),
(95, 'App\\Models\\User', 1, 'auth_token', '92996b09c6e774a8b4c8485e96fe5108bf42dc69a40ae5eb727f8ec61c01324e', '[\"*\"]', '2026-01-06 06:29:16', NULL, '2026-01-06 06:29:09', '2026-01-06 06:29:16'),
(96, 'App\\Models\\User', 1, 'auth_token', '2fe9cf250cb81ae5490311108eec23697a6278ef6f04dfdf01553db328e55a76', '[\"*\"]', '2026-01-06 06:29:28', NULL, '2026-01-06 06:29:27', '2026-01-06 06:29:28'),
(97, 'App\\Models\\User', 6, 'auth_token', 'f3a4c5c9015b6111bfdf8bc49f42e0c7007087e3794446caf3b32f8ae83bb4e0', '[\"*\"]', NULL, NULL, '2026-01-06 06:29:32', '2026-01-06 06:29:32'),
(98, 'App\\Models\\User', 1, 'auth_token', 'bb3c8704e598321db514669f98a8d02e7dc3ac2afde8ec7f5507dd3954f30f4b', '[\"*\"]', '2026-01-06 06:30:49', NULL, '2026-01-06 06:29:44', '2026-01-06 06:30:49'),
(99, 'App\\Models\\User', 6, 'auth_token', '0893a859351db32adaaad7a3fff40a107546250c78a5d259d22baeea911ff82a', '[\"*\"]', NULL, NULL, '2026-01-06 06:31:49', '2026-01-06 06:31:49'),
(100, 'App\\Models\\User', 6, 'auth_token', '7eeb9251c4c2fff75d8365be282416c13bc89f5090b2ad666400b9b464b6866d', '[\"*\"]', NULL, NULL, '2026-01-06 06:31:50', '2026-01-06 06:31:50'),
(101, 'App\\Models\\User', 1, 'auth_token', 'e9286f0f5c6c0da4c10bb9823a1acad6f4617fc700f67cb3cf9e3149beceb65e', '[\"*\"]', '2026-01-06 06:31:52', NULL, '2026-01-06 06:31:51', '2026-01-06 06:31:52'),
(102, 'App\\Models\\User', 6, 'auth_token', '61db6235403a0d11acb43e12cfdaa6ef57ea041cf5ef30130373a4dcc03565e3', '[\"*\"]', '2026-01-06 06:33:07', NULL, '2026-01-06 06:32:06', '2026-01-06 06:33:07'),
(103, 'App\\Models\\User', 1, 'auth_token', 'b8bac839a4fb1cc96d4e0c8fbc65332a048bf2ac731feb22100c4ee421b388ef', '[\"*\"]', '2026-01-06 08:12:32', NULL, '2026-01-06 06:33:15', '2026-01-06 08:12:32'),
(104, 'App\\Models\\User', 10, 'auth_token', '4ef3aec48bfa5230e30d22ac04e3e854a177bd30b9c437db7ac0c3f1420a5520', '[\"*\"]', '2026-01-06 08:13:05', NULL, '2026-01-06 08:12:44', '2026-01-06 08:13:05'),
(105, 'App\\Models\\User', 1, 'auth_token', '48632afd092733a50d2faadbc7ca9328c2a3a139d9dc3d3ae7b2a1b94c3443a9', '[\"*\"]', '2026-01-06 08:14:09', NULL, '2026-01-06 08:13:15', '2026-01-06 08:14:09'),
(106, 'App\\Models\\User', 1, 'auth_token', '850033e52b8b6ff27a9da89b3fe8048a193b271d775e35fe7c345d90d68a8587', '[\"*\"]', '2026-01-06 08:15:32', NULL, '2026-01-06 08:15:11', '2026-01-06 08:15:32');

-- --------------------------------------------------------

--
-- Cấu trúc bảng cho bảng `shifts`
--

CREATE TABLE `shifts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(255) NOT NULL,
  `start_time` time NOT NULL,
  `end_time` time NOT NULL,
  `code` varchar(255) NOT NULL,
  `latitude` double DEFAULT NULL,
  `longitude` double DEFAULT NULL,
  `radius` int(11) NOT NULL DEFAULT 100 COMMENT 'Bán kính cho phép (mét)',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Đang đổ dữ liệu cho bảng `shifts`
--

INSERT INTO `shifts` (`id`, `name`, `start_time`, `end_time`, `code`, `latitude`, `longitude`, `radius`, `created_at`, `updated_at`) VALUES
(1, 'Ca Demo', '08:00:00', '22:00:00', '7WZVPE4K', NULL, NULL, 100, '2025-12-30 06:09:04', '2025-12-30 06:09:04'),
(2, 'Demo2', '20:00:00', '21:00:00', 'H85VXYDW', NULL, NULL, 100, '2025-12-30 06:12:17', '2025-12-30 06:12:17'),
(3, 'Demo3', '20:00:00', '22:00:00', 'CGUQDEQ5', NULL, NULL, 100, '2025-12-30 06:18:15', '2025-12-30 06:18:15'),
(9, 'Demo final', '12:30:00', '17:00:00', 'FDEHGTNI', 10.8064267, 106.6592867, 100, '2025-12-30 17:18:51', '2025-12-30 17:18:51'),
(10, 'Ca Demo', '08:00:00', '17:00:00', 'GVAZUYK0', 10.8064267, 106.6592867, 100, '2025-12-31 02:36:55', '2025-12-31 02:36:55'),
(11, 'Test Full', '00:00:00', '23:00:00', 'UNCWGHFU', 10.8064267, 106.6592867, 100, '2026-01-05 16:34:45', '2026-01-05 16:34:45'),
(12, 'Nay', '12:00:00', '17:00:00', 'W0J3TGHJ', 10.8500082, 106.7721044, 100, '2026-01-06 04:49:56', '2026-01-06 04:49:56'),
(13, 'Demoquay', '16:00:00', '17:00:00', '9M51M4QZ', 10.8499956, 106.7721464, 100, '2026-01-06 08:11:16', '2026-01-06 08:11:16');

-- --------------------------------------------------------

--
-- Cấu trúc bảng cho bảng `users`
--

CREATE TABLE `users` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `google_id` varchar(255) DEFAULT NULL,
  `nfc_uid` varchar(255) DEFAULT NULL COMMENT 'Mã thẻ NFC của nhân viên - dùng cho chấm công Kiosk',
  `nfc_token_hash` varchar(64) DEFAULT NULL COMMENT 'SHA-256 token dùng trong NFC payload (NDEF)',
  `nfc_token_issued_at` datetime DEFAULT NULL COMMENT 'Thời điểm phát hành token NFC',
  `nfc_token_version` smallint(5) UNSIGNED NOT NULL DEFAULT 1 COMMENT 'Version định dạng payload NFC',
  `biometric_id` varchar(255) DEFAULT NULL COMMENT 'ID sinh trắc học (vân tay/khuôn mặt) do FE/OS đăng ký',
  `biometric_registered_at` datetime DEFAULT NULL COMMENT 'Thời điểm đăng ký sinh trắc',
  `phone` varchar(15) DEFAULT NULL,
  `email_verified_at` timestamp NULL DEFAULT NULL,
  `password` varchar(255) NOT NULL,
  `role` enum('admin','manager','staff') NOT NULL DEFAULT 'staff',
  `is_active` tinyint(1) NOT NULL DEFAULT 1 COMMENT 'Trạng thái tài khoản: true=hoạt động, false=bị khóa',
  `deactivated_at` datetime DEFAULT NULL COMMENT 'Thời điểm tài khoản bị khóa',
  `deactivated_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'User ID người khóa (admin/manager)',
  `deactivated_reason` varchar(255) DEFAULT NULL COMMENT 'Lý do khóa tài khoản',
  `hourly_rate` decimal(10,2) NOT NULL DEFAULT 0.00 COMMENT 'Lương theo giờ (VNĐ) - dùng để tính lương tự động',
  `google2fa_secret` text DEFAULT NULL COMMENT 'Mã bí mật Google Authenticator',
  `remember_token` varchar(100) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Đang đổ dữ liệu cho bảng `users`
--

INSERT INTO `users` (`id`, `name`, `email`, `google_id`, `nfc_uid`, `nfc_token_hash`, `nfc_token_issued_at`, `nfc_token_version`, `biometric_id`, `biometric_registered_at`, `phone`, `email_verified_at`, `password`, `role`, `is_active`, `deactivated_at`, `deactivated_by`, `deactivated_reason`, `hourly_rate`, `google2fa_secret`, `remember_token`, `created_at`, `updated_at`) VALUES
(1, 'Admin', 'admin@test.com', NULL, NULL, NULL, NULL, 1, NULL, NULL, '0123456789', NULL, '$2y$10$vXw2bOY12.G1wS/rrU4laeuN02uTIKlNAIC9esrzdMG8BtiAde/Yu', 'admin', 1, NULL, NULL, NULL, 0.00, NULL, NULL, '2025-12-30 05:02:11', '2026-01-05 06:44:12'),
(2, 'Manager', 'manager@test.com', NULL, NULL, NULL, NULL, 1, NULL, NULL, '0987654321', NULL, '$2y$10$rIrHTXijDBdwd6/hIbotLe0h6h5/KrKcnmAP4T9ND/.hdZ9R.62jC', 'manager', 1, NULL, NULL, NULL, 0.00, NULL, NULL, '2025-12-30 05:02:11', '2026-01-05 10:51:39'),
(3, 'Staff', 'staff@test.com', NULL, 'D3:49:3F:28', '35bc79a98263e81f34b88a0d5218cbf058964622cf60116533f3b1e544125d26', '2026-01-06 11:40:52', 1, 'BIO_HASH_1767673777163', '2026-01-06 11:29:37', '0111222333', NULL, '$2y$10$R0dT.MYn7LC55VfOzNOl4eL18Yu5C8TSlJYm.ZETyPF4KeRU/OTV.', 'staff', 1, NULL, NULL, NULL, 0.00, NULL, NULL, '2025-12-30 05:02:12', '2026-01-06 04:40:52'),
(5, 'Nguyễn Chí Thanh_918', 'tn822798@gmail.com', '117110260432624878001', 'A1:B2:C3:D4:E5', NULL, NULL, 1, NULL, NULL, NULL, NULL, '$2y$10$sVYzQaloRCOH355zI2Tptu4YkumenZtiGj3l1bvEsnlzWH1CK.biG', 'staff', 1, NULL, NULL, NULL, 50000.00, '6OPEHWOJAW5GHFJGRDFXWLSXIF7TGA4Z', NULL, '2025-12-31 02:27:03', '2026-01-05 11:49:59'),
(10, '2796_Nguyễn Duy Tài', 'duytai160324@gmail.com', '102347586403588095133', '83:1F:22:28', '578427cad2899aee6b6be8a53a7708ef6685c2e2467a697bcc9c6c6935412b1c', '2026-01-06 15:13:41', 1, 'BIO_HASH_1767687171464', '2026-01-06 15:12:51', NULL, NULL, '$2y$10$xsffcxF3Sf0n2XD2ehZ58u6xAZWXaIDer2G8FbOXta3MWHsUEoJWK', 'staff', 1, NULL, NULL, NULL, 0.00, NULL, NULL, '2026-01-06 08:12:44', '2026-01-06 08:13:41');

--
-- Chỉ mục cho các bảng đã đổ
--

--
-- Chỉ mục cho bảng `attendances`
--
ALTER TABLE `attendances`
  ADD PRIMARY KEY (`id`),
  ADD KEY `attendances_user_id_foreign` (`user_id`),
  ADD KEY `attendances_shift_id_foreign` (`shift_id`);

--
-- Chỉ mục cho bảng `attendance_proofs`
--
ALTER TABLE `attendance_proofs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `attendance_proofs_user_id_index` (`user_id`),
  ADD KEY `attendance_proofs_attendance_id_index` (`attendance_id`),
  ADD KEY `attendance_proofs_method_index` (`method`),
  ADD KEY `attendance_proofs_action_index` (`action`),
  ADD KEY `attendance_proofs_captured_at_index` (`captured_at`);

--
-- Chỉ mục cho bảng `failed_jobs`
--
ALTER TABLE `failed_jobs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`);

--
-- Chỉ mục cho bảng `leave_requests`
--
ALTER TABLE `leave_requests`
  ADD PRIMARY KEY (`id`),
  ADD KEY `leave_requests_user_id_foreign` (`user_id`),
  ADD KEY `leave_requests_approved_by_foreign` (`approved_by`);

--
-- Chỉ mục cho bảng `migrations`
--
ALTER TABLE `migrations`
  ADD PRIMARY KEY (`id`);

--
-- Chỉ mục cho bảng `password_resets`
--
ALTER TABLE `password_resets`
  ADD PRIMARY KEY (`email`);

--
-- Chỉ mục cho bảng `personal_access_tokens`
--
ALTER TABLE `personal_access_tokens`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `personal_access_tokens_token_unique` (`token`),
  ADD KEY `personal_access_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`);

--
-- Chỉ mục cho bảng `shifts`
--
ALTER TABLE `shifts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `shifts_code_unique` (`code`);

--
-- Chỉ mục cho bảng `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `users_email_unique` (`email`),
  ADD UNIQUE KEY `users_google_id_unique` (`google_id`),
  ADD UNIQUE KEY `users_nfc_uid_unique` (`nfc_uid`),
  ADD UNIQUE KEY `users_nfc_token_hash_unique` (`nfc_token_hash`),
  ADD UNIQUE KEY `users_biometric_id_unique` (`biometric_id`);

--
-- AUTO_INCREMENT cho các bảng đã đổ
--

--
-- AUTO_INCREMENT cho bảng `attendances`
--
ALTER TABLE `attendances`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=20;

--
-- AUTO_INCREMENT cho bảng `attendance_proofs`
--
ALTER TABLE `attendance_proofs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT cho bảng `failed_jobs`
--
ALTER TABLE `failed_jobs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT cho bảng `leave_requests`
--
ALTER TABLE `leave_requests`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT cho bảng `migrations`
--
ALTER TABLE `migrations`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=17;

--
-- AUTO_INCREMENT cho bảng `personal_access_tokens`
--
ALTER TABLE `personal_access_tokens`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=107;

--
-- AUTO_INCREMENT cho bảng `shifts`
--
ALTER TABLE `shifts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=14;

--
-- AUTO_INCREMENT cho bảng `users`
--
ALTER TABLE `users`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- Các ràng buộc cho các bảng đã đổ
--

--
-- Các ràng buộc cho bảng `attendances`
--
ALTER TABLE `attendances`
  ADD CONSTRAINT `attendances_shift_id_foreign` FOREIGN KEY (`shift_id`) REFERENCES `shifts` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `attendances_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Các ràng buộc cho bảng `attendance_proofs`
--
ALTER TABLE `attendance_proofs`
  ADD CONSTRAINT `attendance_proofs_attendance_id_foreign` FOREIGN KEY (`attendance_id`) REFERENCES `attendances` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `attendance_proofs_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Các ràng buộc cho bảng `leave_requests`
--
ALTER TABLE `leave_requests`
  ADD CONSTRAINT `leave_requests_approved_by_foreign` FOREIGN KEY (`approved_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `leave_requests_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
