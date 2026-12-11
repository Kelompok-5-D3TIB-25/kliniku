-- phpMyAdmin SQL Dump
-- version 5.2.3
-- https://www.phpmyadmin.net/
--
-- Host: sql311.infinityfree.com
-- Generation Time: Dec 11, 2026 at 03:04 AM
-- Server version: 11.8.10-MariaDB
-- PHP Version: 8.4.28

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `if0_43497622_kliniku`
--

-- --------------------------------------------------------

--
-- Table structure for table `antrean`
--

CREATE TABLE `antrean` (
  `antrean_id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT,
  `antrean_nomor` varchar(20) NOT NULL,
  `antrean_angka` int(10) UNSIGNED NOT NULL,
  `antrean_pasien_user_id` varchar(20) NOT NULL,
  `antrean_dokter_user_id` varchar(20) NOT NULL,
  `antrean_poli_id` tinyint(3) UNSIGNED NOT NULL,
  `antrean_jadwal_id` int(10) UNSIGNED DEFAULT NULL,
  `antrean_tanggal` date NOT NULL,
  `antrean_jenis` enum('online','walkin') NOT NULL DEFAULT 'online',
  `antrean_status` enum('menunggu_checkin','menunggu','dipanggil','sedang_diperiksa','selesai','dilewati','batal') NOT NULL DEFAULT 'menunggu_checkin',
  `antrean_qr_code` varchar(64) NOT NULL,
  `antrean_waktu_checkin` timestamp NULL DEFAULT NULL,
  `antrean_waktu_panggil` timestamp NULL DEFAULT NULL,
  `antrean_waktu_selesai` timestamp NULL DEFAULT NULL,
  `antrean_panggilan_ke` tinyint(3) UNSIGNED NOT NULL DEFAULT 0,
  `antrean_catatan` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`antrean_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `antrean`
--

INSERT INTO `antrean` (`antrean_id`, `antrean_nomor`, `antrean_angka`, `antrean_pasien_user_id`, `antrean_dokter_user_id`, `antrean_poli_id`, `antrean_jadwal_id`, `antrean_tanggal`, `antrean_jenis`, `antrean_status`, `antrean_qr_code`, `antrean_waktu_checkin`, `antrean_waktu_panggil`, `antrean_waktu_selesai`, `antrean_panggilan_ke`, `antrean_catatan`, `created_at`, `updated_at`) VALUES
(1, 'UM-001', 1, 'USR-PAS-0102', 'USR-DOC-001', 1, 3, '2026-12-02', 'online', 'menunggu_checkin', 'KLN-QR-D6564E223E5D4D47550EECD332A4771B', NULL, NULL, NULL, 0, 'Sering sakit perut bagian dekat dada dan mual', '2026-12-02 20:37:24', '2026-12-02 20:37:24'),
(2, 'UM-001', 1, 'USR-PAS-0101', 'USR-DOC-001', 1, NULL, '2026-12-07', 'online', 'menunggu_checkin', 'KLN-QR-25D735CE29002FBD71ED7015F92AA83E', NULL, NULL, NULL, 0, 'Pusing, Mual, kepala berkunang kunang', '2026-12-04 18:05:11', '2026-12-04 18:05:11'),
(3, 'KND-001', 1, 'USR-PAS-0102', 'USR-DOC-004', 5, 15, '2026-12-05', 'online', 'menunggu_checkin', 'KLN-QR-21780F68ED1A9249E5742C9D051C9AE8', '2026-12-06 00:30:58', NULL, NULL, 0, 'pusing mual', '2026-12-04 23:01:40', '2026-12-06 00:30:58'),
(4, 'KND-001', 1, 'USR-PAS-0102', 'USR-DOC-004', 5, 13, '2026-12-08', 'online', 'selesai', 'KLN-QR-44F2E6B013832B3CD163BA2D9348E345', NULL, '2026-12-08 13:05:26', '2026-12-08 13:05:38', 2, 'mual', '2026-12-04 23:07:24', '2026-12-08 13:05:38'),
(5, 'GIG-001', 1, 'USR-PAS-0104', 'USR-DOC-002', 4, 6, '2026-12-07', 'online', 'menunggu_checkin', 'KLN-QR-A13A7D588EC1C037B816AFA84341B6DD', NULL, NULL, NULL, 0, 'gigi sakit berdenyut', '2026-12-05 18:33:52', '2026-12-05 18:33:52'),
(6, 'UM-001', 1, 'USR-PAS-0108', 'USR-DOC-001', 1, 3, '2026-12-09', 'online', 'selesai', 'KLN-QR-7DD97672159F2FEBF2C3E239DA4DD3CC', NULL, '2026-12-09 10:52:13', '2026-12-09 12:05:19', 1, 'Tangan terasa sakit dan kebas', '2026-12-05 19:13:06', '2026-12-09 12:05:19'),
(7, 'UM-002', 2, 'USR-PAS-0110', 'USR-DOC-001', 1, 3, '2026-12-09', 'online', 'menunggu', 'KLN-QR-F78D9BD55E67D56F42603ED5D953495C', '2026-12-09 11:08:30', NULL, NULL, 0, 'lapar, aslam naik', '2026-12-05 20:43:59', '2026-12-09 11:08:30'),
(8, 'UM-001', 1, 'USR-PAS-0111', 'USR-DOC-001', 1, 2, '2026-12-08', 'online', 'batal', 'KLN-QR-4206B0F3AE7E6EB207D50C7964591484', NULL, NULL, NULL, 0, 'Gk ada sih, cuma pengen testing doang kok xixixixi', '2026-12-05 23:02:55', '2026-12-05 23:16:39'),
(9, 'GER-001', 1, 'USR-PAS-0112', 'USR-DOC-005', 2, 17, '2026-12-08', 'online', 'selesai', 'KLN-QR-DBD3540B90B9B33A2708BD9B3F6815E9', '2026-12-08 13:06:48', '2026-12-08 13:09:04', '2026-12-08 13:09:29', 1, 'Mules', '2026-12-05 23:14:49', '2026-12-08 13:09:29'),
(10, 'UM-002', 2, 'USR-PAS-0111', 'USR-DOC-001', 1, NULL, '2026-12-07', 'online', 'batal', 'KLN-QR-ECD74C55DB866F28475EB06ECDD8572F', NULL, NULL, NULL, 0, 'Gk ada sih, cuma pengen testing doang kok xixixixi', '2026-12-05 23:16:39', '2026-12-06 16:27:55'),
(11, 'UM-002', 2, 'USR-PAS-0114', 'USR-DOC-001', 1, 2, '2026-12-08', 'online', 'selesai', 'KLN-QR-AE8AF49600A58CD127C9A044633F626B', NULL, '2026-12-08 14:10:45', '2026-12-08 14:12:17', 1, 'pusing mikirin uas', '2026-12-06 00:52:10', '2026-12-08 14:12:17'),
(12, 'GER-002', 2, 'USR-PAS-0115', 'USR-DOC-005', 2, 17, '2026-12-08', 'online', 'selesai', 'KLN-QR-C72D892B44B74ECB3229C0C925003864', NULL, '2026-12-08 14:12:25', '2026-12-08 22:48:22', 1, 'Nenek kucing saya sakit', '2026-12-06 01:09:45', '2026-12-08 22:48:22'),
(13, 'UM-003', 3, 'USR-PAS-0116', 'USR-DOC-001', 1, 2, '2026-12-08', 'online', 'selesai', 'KLN-QR-7A3F3ACEB5BF557DA7542F36E6F34A59', NULL, '2026-12-09 00:40:23', '2026-12-09 00:40:34', 3, 'Kok Hati saya sakit sekali dok saat melihat dia dengan yang lainnya', '2026-12-06 01:39:53', '2026-12-09 00:40:34'),
(14, 'UM-004', 4, 'USR-PAS-0117', 'USR-DOC-001', 1, 2, '2026-12-08', 'online', 'selesai', 'KLN-QR-1DA3C2A644A2100DC7D5A4B537E12EFE', NULL, '2026-12-08 22:48:54', '2026-12-08 22:48:59', 1, 'pusing', '2026-12-06 09:13:19', '2026-12-08 22:48:59'),
(15, 'UM-005', 5, 'USR-PAS-0118', 'USR-DOC-001', 1, 2, '2026-12-08', 'online', 'selesai', 'KLN-QR-EC94DD4AEC619C608476ABE935CA3C73', '2026-12-08 12:18:11', '2026-12-08 12:20:28', '2026-12-08 12:21:00', 4, 'Flu tak kunjung sembuh', '2026-12-06 11:23:52', '2026-12-08 12:21:00'),
(16, 'GIG-001', 1, 'USR-PAS-0119', 'USR-DOC-002', 4, 7, '2026-12-08', 'online', 'selesai', 'KLN-QR-ADFD91C64D3354F98413B43A0F0C4FF1', '2026-12-08 13:18:11', '2026-12-08 13:18:37', '2026-12-08 13:23:05', 1, 'Gigi sakit dan nyeri ketika dibuat mengunyah', '2026-12-06 11:31:11', '2026-12-08 13:23:05'),
(17, 'UM-003', 3, 'USR-PAS-0120', 'USR-DOC-001', 1, NULL, '2026-12-07', 'online', 'menunggu_checkin', 'KLN-QR-566FC7DA6B12D982BF32A4868274BE9A', NULL, NULL, NULL, 0, 'demam, pusing berputar', '2026-12-06 11:32:38', '2026-12-06 11:32:38'),
(18, 'UM-006', 6, 'USR-PAS-0111', 'USR-DOC-001', 1, 2, '2026-12-08', 'online', 'batal', 'KLN-QR-A9B494DE7DA9DE602160555BD233ADC7', NULL, NULL, NULL, 0, 'demam', '2026-12-06 15:59:00', '2026-12-06 16:28:38'),
(19, 'UM-003', 3, 'USR-PAS-0111', 'USR-DOC-001', 1, 3, '2026-12-09', 'online', 'batal', 'KLN-QR-7F1454E9EE1496F0FD072F584C48CF0A', NULL, NULL, NULL, 0, 'Gk ada sih, cuma pengen testing doang kok xixixixi', '2026-12-06 16:27:56', '2026-12-06 16:32:44'),
(20, 'UM-004', 4, 'USR-PAS-0111', 'USR-DOC-001', 1, NULL, '2026-12-07', 'online', 'batal', 'KLN-QR-1E77D37E9FD63C3DBBDBFA7E554B2F17', NULL, NULL, NULL, 0, 'demam', '2026-12-06 16:28:39', '2026-12-06 16:32:33'),
(21, 'UM-001', 1, 'USR-PAS-0111', 'USR-DOC-001', 1, 4, '2026-12-10', 'online', 'menunggu_checkin', 'KLN-QR-FCE7967F9EEC4B9F91E8EB22F09AB4D1', NULL, NULL, NULL, 0, 'demam', '2026-12-06 16:32:45', '2026-12-06 16:32:45'),
(22, 'UM-001', 1, 'USR-PAS-0111', 'USR-DOC-001', 1, 5, '2026-12-11', 'online', 'menunggu_checkin', 'KLN-QR-A9C51083D1886BD0D82FDDC5295EAB25', NULL, NULL, NULL, 0, 'Demam', '2026-12-06 16:52:02', '2026-12-06 16:52:02'),
(23, 'GIG-002', 2, 'USR-PAS-0111', 'USR-DOC-002', 4, 6, '2026-12-07', 'online', 'batal', 'KLN-QR-210D994CE9F86C1EB3768805751A0646', NULL, NULL, NULL, 0, 'Sakit Gigi', '2026-12-06 16:59:50', '2026-12-06 22:17:31'),
(24, 'GIG-001', 1, 'USR-PAS-0111', 'USR-DOC-002', 4, NULL, '2026-12-06', 'walkin', 'selesai', 'KLN-QR-0177F20FB28C34C37755DC93104C9B86', '2026-12-06 20:11:38', NULL, '2026-12-06 20:23:47', 0, 'Sakit Gigi', '2026-12-06 20:11:38', '2026-12-06 20:23:47'),
(25, 'GIG-002', 2, 'USR-PAS-0121', 'USR-DOC-002', 4, NULL, '2026-12-06', 'walkin', 'selesai', 'KLN-QR-DCAD90E3551F7CFEE28C6F7FF5923CF2', '2026-12-06 20:28:15', NULL, '2026-12-06 20:28:41', 0, 'Sakit', '2026-12-06 20:28:15', '2026-12-06 20:28:41'),
(26, 'GIG-003', 3, 'USR-PAS-0122', 'USR-DOC-002', 4, NULL, '2026-12-06', 'walkin', 'selesai', 'KLN-QR-E65D4BC5383B275C721C475A8868C961', '2026-12-06 20:38:26', NULL, '2026-12-06 20:56:09', 0, 'Sakit', '2026-12-06 20:38:26', '2026-12-06 20:56:09'),
(27, 'GIG-004', 4, 'USR-PAS-0111', 'USR-DOC-002', 4, NULL, '2026-12-06', 'walkin', 'selesai', 'KLN-QR-8A8705B98948EC759B00B013E7FEC143', '2026-12-06 20:51:23', NULL, '2026-12-06 20:57:29', 0, 'Sakit', '2026-12-06 20:51:23', '2026-12-06 20:57:29'),
(28, 'UM-004', 4, 'USR-PAS-0111', 'USR-DOC-001', 1, 3, '2026-12-09', 'online', 'batal', 'KLN-QR-0035426198E95483B0EC0B9ABD5462C1', NULL, NULL, NULL, 0, 'Demam', '2026-12-06 21:46:30', '2026-12-06 22:17:38'),
(29, 'GIG-003', 3, 'USR-PAS-0123', 'USR-DOC-002', 4, 6, '2026-12-07', 'online', 'menunggu_checkin', 'KLN-QR-8EF31C41BF55D4D0990454F1C9964E6D', NULL, NULL, NULL, 0, 'hu', '2026-12-06 22:16:57', '2026-12-06 22:16:57'),
(30, 'GIG-001', 1, 'USR-PAS-0111', 'USR-DOC-002', 4, 8, '2026-12-09', 'online', 'selesai', 'KLN-QR-ECD5F749D40E5F379858A79D646C291A', NULL, '2026-12-09 10:01:46', '2026-12-09 10:01:52', 1, 'Sakit Gigi', '2026-12-06 22:17:39', '2026-12-09 10:01:52'),
(31, 'GIG-004', 4, 'USR-PAS-0111', 'USR-DOC-002', 4, 6, '2026-12-09', 'online', 'menunggu_checkin', 'KLN-QR-08A12A19EC1A7525C9498B1EE0DB79A2', NULL, NULL, NULL, 0, 'Huhu', '2026-12-06 22:18:00', '2026-12-06 22:18:00'),
(32, 'GIG-005', 5, 'USR-PAS-0123', 'USR-DOC-002', 4, NULL, '2026-12-06', 'walkin', 'selesai', 'KLN-QR-C916317991A97AA4752428D7D918FE6F', '2026-12-06 22:59:13', NULL, '2026-12-06 22:59:33', 0, 'Halo', '2026-12-06 22:59:13', '2026-12-06 22:59:33'),
(33, 'KIA-001', 1, 'USR-PAS-0101', 'USR-DOC-003', 3, 12, '2026-12-11', 'online', 'menunggu_checkin', 'KLN-QR-A83B23AFF300094F58C69CD3E4D96353', NULL, NULL, NULL, 0, 'sakit', '2026-12-08 12:11:54', '2026-12-08 12:11:54'),
(34, 'GIG-002', 2, 'USR-PAS-0102', 'USR-DOC-002', 4, 8, '2026-12-09', 'online', 'menunggu_checkin', 'KLN-QR-58AD932387141743E265A36948BF30C5', NULL, NULL, NULL, 0, 'gusi bengkak', '2026-12-08 13:15:53', '2026-12-08 13:15:53'),
(35, 'UM-005', 5, 'USR-PAS-0123', 'USR-DOC-001', 1, 3, '2026-12-09', 'online', 'menunggu_checkin', 'KLN-QR-F27DFFF0FA8C848F1837DC1508E7190F', NULL, NULL, NULL, 0, 'Demam', '2026-12-08 14:35:02', '2026-12-08 14:35:02'),
(36, 'KND-001', 1, 'USR-PAS-0123', 'USR-DOC-004', 5, 15, '2026-12-12', 'online', 'menunggu_checkin', 'KLN-QR-2D42A0749DB81BB1FFF366ABB2784BEF', NULL, NULL, NULL, 0, 'A', '2026-12-08 23:07:57', '2026-12-08 23:07:57'),
(37, 'GER-003', 3, 'USR-PAS-0125', 'USR-DOC-005', 2, 17, '2026-12-08', 'walkin', 'selesai', 'KLN-QR-3AE4D1407870C02A9790A444F7EC04ED', '2026-12-09 00:42:20', '2026-12-09 00:47:30', '2026-12-09 00:52:48', 3, 'sering encok abis angkat semen sama nanem padi dok', '2026-12-09 00:42:20', '2026-12-09 00:52:48'),
(38, 'GIG-003', 3, 'USR-PAS-0126', 'USR-DOC-002', 4, 8, '2026-12-09', 'online', 'menunggu_checkin', 'KLN-QR-C665742393AC2D4E76A1EE3A4B999708', NULL, NULL, NULL, 0, 'gusi bengkak', '2026-12-09 00:58:45', '2026-12-09 00:58:45'),
(39, 'GIG-002', 2, 'USR-PAS-0127', 'USR-DOC-002', 4, 7, '2026-12-08', 'walkin', 'selesai', 'KLN-QR-04BE2D81C9E187C361ABDE62541AA7AE', '2026-12-09 01:04:51', '2026-12-09 01:19:38', '2026-12-09 01:36:10', 6, 'Sariawan', '2026-12-09 01:04:51', '2026-12-09 01:36:10'),
(40, 'KND-001', 1, 'USR-PAS-0102', 'USR-DOC-004', 5, 14, '2026-12-09', 'online', 'sedang_diperiksa', 'KLN-QR-131BE0DF6318A1AE87134DF0D81F954B', '2026-12-09 11:08:01', NULL, NULL, 0, 'mual muntah', '2026-12-09 01:47:37', '2026-12-09 13:22:13'),
(41, 'KND-002', 2, 'USR-PAS-0101', 'USR-DOC-004', 5, 14, '2026-12-09', 'online', 'selesai', 'KLN-QR-CE52AF680987810D925DB33F9456CF13', NULL, NULL, '2026-12-09 09:33:05', 0, 'perut kram dan keluar bercak darah sedikit', '2026-12-09 07:18:49', '2026-12-09 09:33:05'),
(42, 'GIG-001', 1, 'USR-PAS-0111', 'USR-DOC-002', 4, 7, '2026-12-15', 'online', 'menunggu_checkin', 'KLN-QR-359B7D5E4FC4D4B190058E37D8EC4541', NULL, NULL, NULL, 0, 'y', '2026-12-09 07:39:02', '2026-12-09 07:39:02'),
(43, 'UM-001', 1, 'USR-PAS-0101', 'USR-DOC-001', 1, 3, '2026-12-16', 'online', 'menunggu_checkin', 'KLN-QR-970469415D521FA2308C9A9EA3B1EDA8', NULL, NULL, NULL, 0, 'dengkul sakit abis ditendang odgj dok', '2026-12-09 09:57:46', '2026-12-09 09:57:46'),
(44, 'GIG-5.0', 5, 'USR-PAS-0111', 'USR-DOC-002', 4, 8, '2026-12-09', 'walkin', 'menunggu', 'KLN-QR-B09A985D29601E2B037C418F09EE496A', '2026-12-09 02:05:14', NULL, NULL, 0, 'Data uji tambahan', '2026-12-09 02:05:14', '2026-12-09 02:05:14'),
(45, 'GIG-6.0', 6, 'USR-PAS-0123', 'USR-DOC-002', 4, 8, '2026-12-09', 'walkin', 'menunggu', 'KLN-QR-F9BA387EA03628318B9C212118736FDA', '2026-12-09 02:05:14', NULL, NULL, 0, 'Data uji tambahan', '2026-12-09 02:05:14', '2026-12-09 02:05:14'),
(46, 'GIG-7.0', 7, 'USR-PAS-0102', 'USR-DOC-002', 4, 8, '2026-12-09', 'walkin', 'menunggu', 'KLN-QR-555B14B92B7AFC9CA9308E4D149C710C', '2026-12-09 02:05:14', NULL, NULL, 0, 'Data uji tambahan', '2026-12-09 02:05:14', '2026-12-09 02:05:14'),
(47, 'GIG-8.0', 8, 'USR-PAS-0126', 'USR-DOC-002', 4, 8, '2026-12-09', 'walkin', 'menunggu', 'KLN-QR-E500B817CDFB234A924BF1441EB33139', '2026-12-09 02:05:14', NULL, NULL, 0, 'Data uji tambahan', '2026-12-09 02:05:14', '2026-12-09 02:05:14'),
(48, 'GIG-9.0', 9, 'USR-PAS-0101', 'USR-DOC-002', 4, 8, '2026-12-09', 'walkin', 'menunggu', 'KLN-QR-A79B343620B4DBCF17F3AFC8D982CA2C', '2026-12-09 02:05:14', NULL, NULL, 0, 'Data uji tambahan', '2026-12-09 02:05:14', '2026-12-09 02:05:14'),
(51, 'KND-3.0', 3, 'USR-PAS-0123', 'USR-DOC-004', 5, NULL, '2026-12-09', 'walkin', 'dipanggil', 'KLN-QR-514C9B695A8A7890D555A33463D1D0BE', '2026-12-09 02:05:14', '2026-12-09 13:24:39', NULL, 1, 'Data uji tambahan', '2026-12-09 02:05:14', '2026-12-09 13:24:39'),
(52, 'KND-4.0', 4, 'USR-PAS-0102', 'USR-DOC-004', 5, NULL, '2026-12-09', 'walkin', 'menunggu', 'KLN-QR-282B85319C6797F979FD1791975FDFD3', '2026-12-09 02:05:14', NULL, NULL, 0, 'Data uji tambahan', '2026-12-09 02:05:14', '2026-12-09 02:05:14'),
(53, 'KND-5.0', 5, 'USR-PAS-0101', 'USR-DOC-004', 5, NULL, '2026-12-09', 'walkin', 'selesai', 'KLN-QR-FD7D1FD52975034997AA2160DA9C87E6', '2026-12-09 02:05:14', NULL, '2026-12-09 11:15:01', 0, 'Data uji tambahan', '2026-12-09 02:05:14', '2026-12-09 11:15:01'),
(54, 'KND-6.0', 6, 'USR-PAS-0111', 'USR-DOC-004', 5, NULL, '2026-12-09', 'walkin', 'sedang_diperiksa', 'KLN-QR-BC2B2A7EC857D6B72834A7E155857D7C', '2026-12-09 02:05:14', NULL, NULL, 0, 'Data uji tambahan', '2026-12-09 02:05:14', '2026-12-09 13:29:16'),
(55, 'KND-7.0', 7, 'USR-PAS-0125', 'USR-DOC-004', 5, NULL, '2026-12-09', 'walkin', 'menunggu', 'KLN-QR-CF0E273791126C692D011645E8D13714', '2026-12-09 02:05:14', NULL, NULL, 0, 'Data uji tambahan', '2026-12-09 02:05:14', '2026-12-09 02:05:14'),
(58, 'UM-006', 6, 'USR-PAS-0129', 'USR-DOC-001', 1, 3, '2026-12-09', 'walkin', 'menunggu', 'KLN-QR-F53188127125255E3124CEE45B6FC507', '2026-12-09 10:03:08', NULL, NULL, 0, 'cek rutin', '2026-12-09 10:03:08', '2026-12-09 10:03:08'),
(59, 'GIG-010', 10, 'USR-PAS-0126', 'USR-DOC-002', 4, 9, '2026-12-09', 'online', 'menunggu_checkin', 'KLN-QR-F13AD8CE0AE618956D9E00D3D384D0B3', NULL, NULL, NULL, 0, 'sariawan', '2026-12-09 10:59:59', '2026-12-09 10:59:59'),
(60, 'KND-008', 8, 'USR-PAS-0130', 'USR-DOC-004', 5, 14, '2026-12-09', 'online', 'selesai', 'KLN-QR-068199D4BEFCCF0372D39819165564EA', '2026-12-09 11:17:04', '2026-12-09 11:18:41', '2026-12-09 11:23:28', 1, 'Mual Muntah Sakit Perut', '2026-12-09 11:05:44', '2026-12-09 11:23:28'),
(61, 'KND-009', 9, 'USR-PAS-0130', 'USR-DOC-004', 5, 14, '2026-12-09', 'online', 'selesai', 'KLN-QR-2995A2CF0DDA3D7C414018DD26346D41', '2026-12-09 13:16:51', '2026-12-09 13:17:39', '2026-12-09 13:19:31', 1, 'Badan panas, Pusing, Batuk Pilek', '2026-12-09 11:27:25', '2026-12-09 13:19:31'),
(62, 'KIA-001', 1, 'USR-PAS-0101', 'USR-DOC-003', 3, 24, '2026-12-15', 'online', 'menunggu_checkin', 'KLN-QR-F3F662754BBC7B7294F2CF789C7E29DE', NULL, NULL, NULL, 0, 'cek rutin', '2026-12-09 12:50:27', '2026-12-09 12:50:27'),
(63, 'KIA-001', 1, 'USR-PAS-0101', 'USR-DOC-003', 3, 10, '2026-12-14', 'online', 'menunggu_checkin', 'KLN-QR-0F81748D8C3A3394CFDD51329A59E7DC', NULL, NULL, NULL, 0, 'cek rutin', '2026-12-09 12:57:59', '2026-12-09 12:57:59'),
(64, 'KND-001', 1, 'USR-PAS-0130', 'USR-DOC-004', 5, 14, '2026-12-10', 'online', 'menunggu_checkin', 'KLN-QR-2B51B51E902EB98762B20D626E12D35B', NULL, NULL, NULL, 0, 'pusing', '2026-12-09 13:10:16', '2026-12-09 13:10:16');

-- --------------------------------------------------------

--
-- Table structure for table `cache`
--

CREATE TABLE `cache` (
  `key` varchar(255) NOT NULL,
  `value` mediumtext NOT NULL,
  `expiration` bigint(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `cache`
--

INSERT INTO `cache` (`key`, `value`, `expiration`) VALUES
('laravel-cache-004d41fdaf8ff217828800905ed46822', 'i:1;', 1796752004),
('laravel-cache-004d41fdaf8ff217828800905ed46822:timer', 'i:1796752004;', 1796752004),
('laravel-cache-06e156cb9344edfc85cd502687cf928a', 'i:5;', 1796773187),
('laravel-cache-06e156cb9344edfc85cd502687cf928a:timer', 'i:1796773187;', 1796773187),
('laravel-cache-074d798fd0bdfda61d41c392951c03df', 'i:1;', 1796569443),
('laravel-cache-074d798fd0bdfda61d41c392951c03df:timer', 'i:1796569443;', 1796569443),
('laravel-cache-0a49c8921dff93484c90d3df7a86d73a', 'i:1;', 1796527318),
('laravel-cache-0a49c8921dff93484c90d3df7a86d73a:timer', 'i:1796527318;', 1796527318),
('laravel-cache-0bf8b845795b01f7d7a507be08125fe5', 'i:1;', 1796738096),
('laravel-cache-0bf8b845795b01f7d7a507be08125fe5:timer', 'i:1796738096;', 1796738096),
('laravel-cache-0f5078c0ec68e8c9b5ca414c5a264063', 'i:1;', 1796747793),
('laravel-cache-0f5078c0ec68e8c9b5ca414c5a264063:timer', 'i:1796747793;', 1796747793),
('laravel-cache-160b90d8d6ae550a9fa8bb52f693be98', 'i:1;', 1796466241),
('laravel-cache-160b90d8d6ae550a9fa8bb52f693be98:timer', 'i:1796466241;', 1796466241),
('laravel-cache-16bddd2109ad618f4da6c767d4c33537', 'i:1;', 1796468316),
('laravel-cache-16bddd2109ad618f4da6c767d4c33537:timer', 'i:1796468316;', 1796468316),
('laravel-cache-1a1b5032e848e761eaf54e7125b7e3ff', 'i:1;', 1796779545),
('laravel-cache-1a1b5032e848e761eaf54e7125b7e3ff:timer', 'i:1796779545;', 1796779545),
('laravel-cache-1af6fa14c7bd8d67b21f922cef87c7a1', 'i:3;', 1796519569),
('laravel-cache-1af6fa14c7bd8d67b21f922cef87c7a1:timer', 'i:1796519569;', 1796519569),
('laravel-cache-1ba50901afe33ad0c4d2853281bfc39c', 'i:1;', 1796773116),
('laravel-cache-1ba50901afe33ad0c4d2853281bfc39c:timer', 'i:1796773116;', 1796773116),
('laravel-cache-1bc88985842267340c7360e64dc11638', 'i:1;', 1796793008),
('laravel-cache-1bc88985842267340c7360e64dc11638:timer', 'i:1796793008;', 1796793008),
('laravel-cache-203c2a58f354d26fe8b7e5b6bfd36dea', 'i:2;', 1796745373),
('laravel-cache-203c2a58f354d26fe8b7e5b6bfd36dea:timer', 'i:1796745373;', 1796745373),
('laravel-cache-20a774d3344754de2e10a6f6aec29494', 'i:1;', 1796489526),
('laravel-cache-20a774d3344754de2e10a6f6aec29494:timer', 'i:1796489526;', 1796489526),
('laravel-cache-2135b4d4c80850f01bd22677e14bfd7f', 'i:1;', 1796793031),
('laravel-cache-2135b4d4c80850f01bd22677e14bfd7f:timer', 'i:1796793031;', 1796793031),
('laravel-cache-215daf94b2dc729c0d00a2bb5d3dfea2', 'i:1;', 1796747815),
('laravel-cache-215daf94b2dc729c0d00a2bb5d3dfea2:timer', 'i:1796747815;', 1796747815),
('laravel-cache-21911cbcf0be2129fd2629eb2d53ff5f', 'i:1;', 1796527782),
('laravel-cache-21911cbcf0be2129fd2629eb2d53ff5f:timer', 'i:1796527782;', 1796527782),
('laravel-cache-21ab53cc1c93846669cc22aa72a1184c', 'i:1;', 1796213701),
('laravel-cache-21ab53cc1c93846669cc22aa72a1184c:timer', 'i:1796213701;', 1796213701),
('laravel-cache-2233a4fcec858664d5954b5b4b85cbdb', 'i:2;', 1796706739),
('laravel-cache-2233a4fcec858664d5954b5b4b85cbdb:timer', 'i:1796706739;', 1796706739),
('laravel-cache-238ca358a8274dc482263a4c7e3a8e80', 'i:11;', 1796488272),
('laravel-cache-238ca358a8274dc482263a4c7e3a8e80:timer', 'i:1796488272;', 1796488272),
('laravel-cache-2505326b3ccb65102d95ca5cd03fcc8f', 'i:1;', 1796467254),
('laravel-cache-2505326b3ccb65102d95ca5cd03fcc8f:timer', 'i:1796467254;', 1796467254),
('laravel-cache-26ac9ffac8f2ec528975fa3d66e20097', 'i:6;', 1796527994),
('laravel-cache-26ac9ffac8f2ec528975fa3d66e20097:timer', 'i:1796527994;', 1796527994),
('laravel-cache-26f92efa11e631acc7dff4501255f529', 'i:1;', 1796214801),
('laravel-cache-26f92efa11e631acc7dff4501255f529:timer', 'i:1796214801;', 1796214801),
('laravel-cache-2770e1780b6cf18c0bb42cde0a4ea2f7', 'i:2;', 1796681420),
('laravel-cache-2770e1780b6cf18c0bb42cde0a4ea2f7:timer', 'i:1796681420;', 1796681420),
('laravel-cache-2849512f784efc7f5e29d75f77f05fc2', 'i:1;', 1796786026),
('laravel-cache-2849512f784efc7f5e29d75f77f05fc2:timer', 'i:1796786026;', 1796786026),
('laravel-cache-2c7701ad8b382e675b4379dad7de1d68', 'i:1;', 1796492407),
('laravel-cache-2c7701ad8b382e675b4379dad7de1d68:timer', 'i:1796492407;', 1796492407),
('laravel-cache-2de2fc770de35175090b9db46ef2f863', 'i:1;', 1796556285),
('laravel-cache-2de2fc770de35175090b9db46ef2f863:timer', 'i:1796556285;', 1796556285),
('laravel-cache-2ee0d9565e39060d342d21e4d5cc5279', 'i:1;', 1796492382),
('laravel-cache-2ee0d9565e39060d342d21e4d5cc5279:timer', 'i:1796492382;', 1796492382),
('laravel-cache-2f19c3c90ad7eeb2db34656801f8be2d', 'i:1;', 1796792326),
('laravel-cache-2f19c3c90ad7eeb2db34656801f8be2d:timer', 'i:1796792326;', 1796792326),
('laravel-cache-31503e0a0a95e62e6ba6bbb73e90b09c', 'i:1;', 1796711700),
('laravel-cache-31503e0a0a95e62e6ba6bbb73e90b09c:timer', 'i:1796711700;', 1796711700),
('laravel-cache-3165ed1f66c00e01e9f373e5b1c2a693', 'i:1;', 1796215417),
('laravel-cache-3165ed1f66c00e01e9f373e5b1c2a693:timer', 'i:1796215417;', 1796215417),
('laravel-cache-361dbf68167ee8b954286ff3a88da047', 'i:1;', 1796528340),
('laravel-cache-361dbf68167ee8b954286ff3a88da047:timer', 'i:1796528340;', 1796528340),
('laravel-cache-36214af4c1d45dbbf2d581c6fba72218', 'i:1;', 1796483550),
('laravel-cache-36214af4c1d45dbbf2d581c6fba72218:timer', 'i:1796483550;', 1796483550),
('laravel-cache-37ca88bc946d2f5f2f7a6df527a67787', 'i:1;', 1796469167),
('laravel-cache-37ca88bc946d2f5f2f7a6df527a67787:timer', 'i:1796469167;', 1796469167),
('laravel-cache-3be32da9b1bcc7614ddc584a2c97aa3f', 'i:1;', 1796569454),
('laravel-cache-3be32da9b1bcc7614ddc584a2c97aa3f:timer', 'i:1796569454;', 1796569454),
('laravel-cache-3cce2a5fe1836908e3007652c8449e2a', 'i:1;', 1796378536),
('laravel-cache-3cce2a5fe1836908e3007652c8449e2a:timer', 'i:1796378536;', 1796378536),
('laravel-cache-3e8d665d6c3c27d85b74a3d622f7fb1b', 'i:1;', 1796597653),
('laravel-cache-3e8d665d6c3c27d85b74a3d622f7fb1b:timer', 'i:1796597653;', 1796597653),
('laravel-cache-3fb4657b66d72b9a7f6f333dabc86aea', 'i:6;', 1796483800),
('laravel-cache-3fb4657b66d72b9a7f6f333dabc86aea:timer', 'i:1796483800;', 1796483800),
('laravel-cache-40b2e24b8c9d1f03d82ab3452f0ee9d6', 'i:5;', 1796868450),
('laravel-cache-40b2e24b8c9d1f03d82ab3452f0ee9d6:timer', 'i:1796868450;', 1796868450),
('laravel-cache-43b50979781b7c19dff2ee2801df816a', 'i:1;', 1796466788),
('laravel-cache-43b50979781b7c19dff2ee2801df816a:timer', 'i:1796466788;', 1796466788),
('laravel-cache-4623bab7c731b92c8222b8254d18f694', 'i:1;', 1796490523),
('laravel-cache-4623bab7c731b92c8222b8254d18f694:timer', 'i:1796490523;', 1796490523),
('laravel-cache-4626898c24319637aed9f7961a510d26', 'i:1;', 1796786055),
('laravel-cache-4626898c24319637aed9f7961a510d26:timer', 'i:1796786055;', 1796786055),
('laravel-cache-4857b422c163e3d83097ecca86c4433e', 'i:1;', 1796197136),
('laravel-cache-4857b422c163e3d83097ecca86c4433e:timer', 'i:1796197136;', 1796197136),
('laravel-cache-4b9f132a5f60615f8e5be3fc44c9cf14', 'i:1;', 1796788673),
('laravel-cache-4b9f132a5f60615f8e5be3fc44c9cf14:timer', 'i:1796788673;', 1796788673),
('laravel-cache-4e868653a666ce415da5896ba3f70a42', 'i:2;', 1796752887),
('laravel-cache-4e868653a666ce415da5896ba3f70a42:timer', 'i:1796752887;', 1796752887),
('laravel-cache-522adc8de296f3166dbb8823dc5c959c', 'i:1;', 1796775266),
('laravel-cache-522adc8de296f3166dbb8823dc5c959c:timer', 'i:1796775266;', 1796775266),
('laravel-cache-543e6a778dbc703f9df600d5ad57dede', 'i:1;', 1796792410),
('laravel-cache-543e6a778dbc703f9df600d5ad57dede:timer', 'i:1796792410;', 1796792410),
('laravel-cache-54a6a89182c15f78a0c87dd8e942d2f7', 'i:1;', 1796784631),
('laravel-cache-54a6a89182c15f78a0c87dd8e942d2f7:timer', 'i:1796784631;', 1796784631),
('laravel-cache-5545a3dcf3f3589386304a2176f602dc', 'i:1;', 1796215438),
('laravel-cache-5545a3dcf3f3589386304a2176f602dc:timer', 'i:1796215438;', 1796215438),
('laravel-cache-55be65ca12a1bc0c543e250919cdd2e2', 'i:1;', 1796469402),
('laravel-cache-55be65ca12a1bc0c543e250919cdd2e2:timer', 'i:1796469402;', 1796469402),
('laravel-cache-56b438e9002ba79193c2b2e8953ccc3a', 'i:1;', 1796703274),
('laravel-cache-56b438e9002ba79193c2b2e8953ccc3a:timer', 'i:1796703274;', 1796703274),
('laravel-cache-598326b11ee51d7071a6fbbb3e1cfe94', 'i:1;', 1796469385),
('laravel-cache-598326b11ee51d7071a6fbbb3e1cfe94:timer', 'i:1796469385;', 1796469385),
('laravel-cache-59f7d024527caa32542e10a275be8974', 'i:1;', 1796568832),
('laravel-cache-59f7d024527caa32542e10a275be8974:timer', 'i:1796568832;', 1796568832),
('laravel-cache-5ac8f6a6898af5b566187d43797afd28', 'i:2;', 1796488290),
('laravel-cache-5ac8f6a6898af5b566187d43797afd28:timer', 'i:1796488290;', 1796488290),
('laravel-cache-5cda4457016bf085e2abd08d9cbbe158', 'i:1;', 1796537200),
('laravel-cache-5cda4457016bf085e2abd08d9cbbe158:timer', 'i:1796537200;', 1796537200),
('laravel-cache-5cf7618d859b9f9aa6ffa9357e12fd6e', 'i:1;', 1796739411),
('laravel-cache-5cf7618d859b9f9aa6ffa9357e12fd6e:timer', 'i:1796739411;', 1796739411),
('laravel-cache-5d009790e193e5448417770d79cfb2c8', 'i:1;', 1796622533),
('laravel-cache-5d009790e193e5448417770d79cfb2c8:timer', 'i:1796622533;', 1796622533),
('laravel-cache-5dabb318f4e94dee400f32e7ddb1c330', 'i:1;', 1796771913),
('laravel-cache-5dabb318f4e94dee400f32e7ddb1c330:timer', 'i:1796771913;', 1796771913),
('laravel-cache-5e3fe2739b2ae56f20779d0ec8c490b2', 'i:1;', 1796792380),
('laravel-cache-5e3fe2739b2ae56f20779d0ec8c490b2:timer', 'i:1796792380;', 1796792380),
('laravel-cache-5f4f3c294eb5f04bbccfcefff09f1af0', 'i:1;', 1796781368),
('laravel-cache-5f4f3c294eb5f04bbccfcefff09f1af0:timer', 'i:1796781368;', 1796781368),
('laravel-cache-61b055d56ff20a4a1d59bb142e3e1ba6', 'i:1;', 1796788701),
('laravel-cache-61b055d56ff20a4a1d59bb142e3e1ba6:timer', 'i:1796788701;', 1796788701),
('laravel-cache-620b85c0e3cdb3371bed11f151001cc4', 'i:1;', 1796749120),
('laravel-cache-620b85c0e3cdb3371bed11f151001cc4:timer', 'i:1796749120;', 1796749120),
('laravel-cache-62a283b6fd13403c4798e67423a8a0ac', 'i:1;', 1796492596),
('laravel-cache-62a283b6fd13403c4798e67423a8a0ac:timer', 'i:1796492596;', 1796492596),
('laravel-cache-65672e0b2893bc1a22bd767aae41e0da', 'i:12;', 1796712084),
('laravel-cache-65672e0b2893bc1a22bd767aae41e0da:timer', 'i:1796712084;', 1796712084),
('laravel-cache-674d11bd5b477a1549b1c34598f11c3b', 'i:2;', 1796741767),
('laravel-cache-674d11bd5b477a1549b1c34598f11c3b:timer', 'i:1796741767;', 1796741767),
('laravel-cache-686d48b4e886ea0fbcb2b1d67e77a7b9', 'i:1;', 1796711714),
('laravel-cache-686d48b4e886ea0fbcb2b1d67e77a7b9:timer', 'i:1796711714;', 1796711714),
('laravel-cache-69d7ef07c1b2599b0f2ff4b885176dd7', 'i:1;', 1796742313),
('laravel-cache-69d7ef07c1b2599b0f2ff4b885176dd7:timer', 'i:1796742313;', 1796742313),
('laravel-cache-6aee7582629c7f6def168743ebc0f52e', 'i:1;', 1796738096),
('laravel-cache-6aee7582629c7f6def168743ebc0f52e:timer', 'i:1796738096;', 1796738096),
('laravel-cache-6c162177862bddda9b69586d2ebcbc4e', 'i:1;', 1796706273),
('laravel-cache-6c162177862bddda9b69586d2ebcbc4e:timer', 'i:1796706273;', 1796706273),
('laravel-cache-6e3987fe93385d6ba155782b206fc159', 'i:1;', 1796527959),
('laravel-cache-6e3987fe93385d6ba155782b206fc159:timer', 'i:1796527959;', 1796527959),
('laravel-cache-745ccbb83027af563168f9d1f94b289b', 'i:1;', 1796792232),
('laravel-cache-745ccbb83027af563168f9d1f94b289b:timer', 'i:1796792232;', 1796792232),
('laravel-cache-79c379064a25eab789eb12cc0f66374b', 'i:1;', 1796792443),
('laravel-cache-79c379064a25eab789eb12cc0f66374b:timer', 'i:1796792443;', 1796792443),
('laravel-cache-7b0addeda1434b1be211ede6626dc100', 'i:4;', 1796738191),
('laravel-cache-7b0addeda1434b1be211ede6626dc100:timer', 'i:1796738191;', 1796738191),
('laravel-cache-7c2e5d53734b17ac990455f5b8596c97', 'i:7;', 1796528009),
('laravel-cache-7c2e5d53734b17ac990455f5b8596c97:timer', 'i:1796528009;', 1796528009),
('laravel-cache-7cc65e9c59716cc9815097119d0fc317', 'i:7;', 1796519654),
('laravel-cache-7cc65e9c59716cc9815097119d0fc317:timer', 'i:1796519654;', 1796519654),
('laravel-cache-7f539d6b404330471c44e1d52f1958d3', 'i:1;', 1796780086),
('laravel-cache-7f539d6b404330471c44e1d52f1958d3:timer', 'i:1796780086;', 1796780086),
('laravel-cache-80a58b5a33a90c30fda545ea28a25b82', 'i:1;', 1796473109),
('laravel-cache-80a58b5a33a90c30fda545ea28a25b82:timer', 'i:1796473109;', 1796473109),
('laravel-cache-870277ece6872c43446662d19738b958', 'i:1;', 1796474572),
('laravel-cache-870277ece6872c43446662d19738b958:timer', 'i:1796474572;', 1796474572),
('laravel-cache-8744515a14f5be65ca635484bdac1115', 'i:1;', 1796214828),
('laravel-cache-8744515a14f5be65ca635484bdac1115:timer', 'i:1796214828;', 1796214828),
('laravel-cache-893c4097c7199beb913f36e4e066fc46', 'i:1;', 1796378670),
('laravel-cache-893c4097c7199beb913f36e4e066fc46:timer', 'i:1796378670;', 1796378670),
('laravel-cache-8a9293dac9dc0ec5c1497a837c30d67e', 'i:13;', 1796213763),
('laravel-cache-8a9293dac9dc0ec5c1497a837c30d67e:timer', 'i:1796213763;', 1796213763),
('laravel-cache-8b0ea7e782f1ace9dfab9738d01cd2ed', 'i:1;', 1796483384),
('laravel-cache-8b0ea7e782f1ace9dfab9738d01cd2ed:timer', 'i:1796483384;', 1796483384),
('laravel-cache-914fea137ae53d893defc5d9d6d9fd61', 'i:1;', 1796703032),
('laravel-cache-914fea137ae53d893defc5d9d6d9fd61:timer', 'i:1796703032;', 1796703032),
('laravel-cache-9203b999cc886110c884bd973fede035', 'i:1;', 1796393404),
('laravel-cache-9203b999cc886110c884bd973fede035:timer', 'i:1796393404;', 1796393404),
('laravel-cache-924de2ad0d86df15dd123c0722272f72', 'i:1;', 1796711654),
('laravel-cache-924de2ad0d86df15dd123c0722272f72:timer', 'i:1796711654;', 1796711654),
('laravel-cache-9361a31e3bc6e8599bc8961fc42cead2', 'i:12;', 1796792433),
('laravel-cache-9361a31e3bc6e8599bc8961fc42cead2:timer', 'i:1796792433;', 1796792433),
('laravel-cache-974faa1c9b1f9541b295335e366a7021', 'i:1;', 1796519593),
('laravel-cache-974faa1c9b1f9541b295335e366a7021:timer', 'i:1796519593;', 1796519593),
('laravel-cache-9856f0a08a8fe9c9b80c4cc7d12aee9d', 'i:1;', 1796474102),
('laravel-cache-9856f0a08a8fe9c9b80c4cc7d12aee9d:timer', 'i:1796474102;', 1796474102),
('laravel-cache-98e1cc25cfba45b099ed7c4e80d7c17f', 'i:1;', 1796488272),
('laravel-cache-98e1cc25cfba45b099ed7c4e80d7c17f:timer', 'i:1796488272;', 1796488272),
('laravel-cache-9a270cac1fcd404336d1ed99e950607e', 'i:6;', 1796868450),
('laravel-cache-9a270cac1fcd404336d1ed99e950607e:timer', 'i:1796868450;', 1796868450),
('laravel-cache-9ab787d85f785fb8df4c309b1ad7b063', 'i:1;', 1796468336),
('laravel-cache-9ab787d85f785fb8df4c309b1ad7b063:timer', 'i:1796468336;', 1796468336),
('laravel-cache-9b12a7eb801ad768d0c49f13bc61a66b', 'i:1;', 1796483413),
('laravel-cache-9b12a7eb801ad768d0c49f13bc61a66b:timer', 'i:1796483413;', 1796483413),
('laravel-cache-9d3226bf0a3febc769335a939182d635', 'i:1;', 1796466821),
('laravel-cache-9d3226bf0a3febc769335a939182d635:timer', 'i:1796466821;', 1796466821),
('laravel-cache-9d56c127005cde7fcba00aabcfd41b80', 'i:1;', 1796400034),
('laravel-cache-9d56c127005cde7fcba00aabcfd41b80:timer', 'i:1796400034;', 1796400034),
('laravel-cache-9d91e6fb70fc57f1b672d89520601fde', 'i:1;', 1796378981),
('laravel-cache-9d91e6fb70fc57f1b672d89520601fde:timer', 'i:1796378981;', 1796378981),
('laravel-cache-a0b41f65167acd0efd141e2908eb0ffb', 'i:1;', 1796742553),
('laravel-cache-a0b41f65167acd0efd141e2908eb0ffb:timer', 'i:1796742553;', 1796742553),
('laravel-cache-a438bf76575c0011becedbf3ee425fb6', 'i:6;', 1796215309),
('laravel-cache-a438bf76575c0011becedbf3ee425fb6:timer', 'i:1796215309;', 1796215309),
('laravel-cache-a4bb7230607c4039d16fe3bb54231ad4', 'i:3;', 1796520898),
('laravel-cache-a4bb7230607c4039d16fe3bb54231ad4:timer', 'i:1796520898;', 1796520898),
('laravel-cache-a4bbfd27b1d72161f112752bec303d4a', 'i:3;', 1796379031),
('laravel-cache-a4bbfd27b1d72161f112752bec303d4a:timer', 'i:1796379031;', 1796379031),
('laravel-cache-a4c2615d7ba47661b4f8f633d9e9a8ea', 'i:1;', 1796703174),
('laravel-cache-a4c2615d7ba47661b4f8f633d9e9a8ea:timer', 'i:1796703174;', 1796703174),
('laravel-cache-a5222bfae4051f9b171f5874221cd1c9', 'i:1;', 1796469081),
('laravel-cache-a5222bfae4051f9b171f5874221cd1c9:timer', 'i:1796469081;', 1796469081),
('laravel-cache-aa5aa09ba3a2e662e7a9ca900f3ee926', 'i:1;', 1796468929),
('laravel-cache-aa5aa09ba3a2e662e7a9ca900f3ee926:timer', 'i:1796468929;', 1796468929),
('laravel-cache-af93a8c619e0e7c4a7a6e31d6b8b6196', 'i:1;', 1796527944),
('laravel-cache-af93a8c619e0e7c4a7a6e31d6b8b6196:timer', 'i:1796527944;', 1796527944),
('laravel-cache-afbb40ab94ce531e52254fbf92f7da8b', 'i:2;', 1796740697),
('laravel-cache-afbb40ab94ce531e52254fbf92f7da8b:timer', 'i:1796740697;', 1796740697),
('laravel-cache-b06f627d8df3f0fc93010888dc10b303', 'i:1;', 1796474625),
('laravel-cache-b06f627d8df3f0fc93010888dc10b303:timer', 'i:1796474625;', 1796474625),
('laravel-cache-b1ff3e959c9ec381a0b5e39addb03642', 'i:1;', 1796475469),
('laravel-cache-b1ff3e959c9ec381a0b5e39addb03642:timer', 'i:1796475469;', 1796475469),
('laravel-cache-b251260ffd3774978f1c09c21eec9027', 'i:1;', 1796752870),
('laravel-cache-b251260ffd3774978f1c09c21eec9027:timer', 'i:1796752870;', 1796752870),
('laravel-cache-b485338d70fca0c6a2c84aac58689e1a', 'i:15;', 1796750324),
('laravel-cache-b485338d70fca0c6a2c84aac58689e1a:timer', 'i:1796750324;', 1796750324),
('laravel-cache-b4d3de271eb2cbeb755ace693d835ddb', 'i:5;', 1796466884),
('laravel-cache-b4d3de271eb2cbeb755ace693d835ddb:timer', 'i:1796466884;', 1796466884),
('laravel-cache-b65b5f3138c62c40705c4df1c769d310', 'i:1;', 1796772108),
('laravel-cache-b65b5f3138c62c40705c4df1c769d310:timer', 'i:1796772108;', 1796772108),
('laravel-cache-bb64c3ab1496da266e5cdf0fd9814795', 'i:1;', 1796519542),
('laravel-cache-bb64c3ab1496da266e5cdf0fd9814795:timer', 'i:1796519542;', 1796519542),
('laravel-cache-bcf76c538dc070365b146832b9b869fb', 'i:1;', 1796780502),
('laravel-cache-bcf76c538dc070365b146832b9b869fb:timer', 'i:1796780502;', 1796780502),
('laravel-cache-bf1f3333ded7562f38ae85af846787ff', 'i:1;', 1796741287),
('laravel-cache-bf1f3333ded7562f38ae85af846787ff:timer', 'i:1796741287;', 1796741287),
('laravel-cache-bfba6cfed1ab4f25cf180c5e44a1bfa5', 'i:12;', 1796468360),
('laravel-cache-bfba6cfed1ab4f25cf180c5e44a1bfa5:timer', 'i:1796468360;', 1796468360),
('laravel-cache-c0d5f6f5cd0a679e21b44ab66b18af41', 'i:1;', 1796197357),
('laravel-cache-c0d5f6f5cd0a679e21b44ab66b18af41:timer', 'i:1796197357;', 1796197357),
('laravel-cache-c39cdd7ebe3d858498e730636dafdecd', 'i:1;', 1796739383),
('laravel-cache-c39cdd7ebe3d858498e730636dafdecd:timer', 'i:1796739383;', 1796739383),
('laravel-cache-c41460454b3013138d10c4401ae47f30', 'i:2;', 1796738145),
('laravel-cache-c41460454b3013138d10c4401ae47f30:timer', 'i:1796738145;', 1796738145),
('laravel-cache-c465b5d7f13a0feb1b5300cc774ec9cf', 'i:1;', 1796556218),
('laravel-cache-c465b5d7f13a0feb1b5300cc774ec9cf:timer', 'i:1796556218;', 1796556218),
('laravel-cache-c57905f5a01afcff78ea0e5f426836a4', 'i:1;', 1796213681),
('laravel-cache-c57905f5a01afcff78ea0e5f426836a4:timer', 'i:1796213681;', 1796213681),
('laravel-cache-cb7b547c5088e106472d82aa47aa4f00', 'i:1;', 1796785955),
('laravel-cache-cb7b547c5088e106472d82aa47aa4f00:timer', 'i:1796785955;', 1796785955),
('laravel-cache-cf0170eb1c045321cd6ef63729bca6e1', 'i:1;', 1796475469),
('laravel-cache-cf0170eb1c045321cd6ef63729bca6e1:timer', 'i:1796475469;', 1796475469),
('laravel-cache-cf3b74e88721d286fee214a0db00f07d', 'i:1;', 1796483427),
('laravel-cache-cf3b74e88721d286fee214a0db00f07d:timer', 'i:1796483427;', 1796483427),
('laravel-cache-cf3c8b83b05484ae21a3ab4edd2558d6', 'i:2;', 1796748535),
('laravel-cache-cf3c8b83b05484ae21a3ab4edd2558d6:timer', 'i:1796748535;', 1796748535),
('laravel-cache-d1eeef2c1d402dc1f2f25062a7a35f74', 'i:5;', 1796467350),
('laravel-cache-d1eeef2c1d402dc1f2f25062a7a35f74:timer', 'i:1796467350;', 1796467350),
('laravel-cache-d3776c8886144581394b17af2290e08f', 'i:9;', 1796474687),
('laravel-cache-d3776c8886144581394b17af2290e08f:timer', 'i:1796474687;', 1796474687),
('laravel-cache-d45fc23466ad45dd16c2fe2a60e7a49d', 'i:1;', 1796537200),
('laravel-cache-d45fc23466ad45dd16c2fe2a60e7a49d:timer', 'i:1796537200;', 1796537200),
('laravel-cache-d720e40fae01c736ef186f3be53d7d9a', 'i:1;', 1796489485),
('laravel-cache-d720e40fae01c736ef186f3be53d7d9a:timer', 'i:1796489485;', 1796489485),
('laravel-cache-d85e334099df006b00dba4d49ad534bd', 'i:1;', 1796518722),
('laravel-cache-d85e334099df006b00dba4d49ad534bd:timer', 'i:1796518722;', 1796518722),
('laravel-cache-dfa842edd22ffc3c8ec25ef85a3f3cde', 'i:1;', 1796547507);
INSERT INTO `cache` (`key`, `value`, `expiration`) VALUES
('laravel-cache-dfa842edd22ffc3c8ec25ef85a3f3cde:timer', 'i:1796547507;', 1796547507),
('laravel-cache-e07c716fb6768f3d9cf8917d67f4ecfd', 'i:1;', 1796527747),
('laravel-cache-e07c716fb6768f3d9cf8917d67f4ecfd:timer', 'i:1796527747;', 1796527747),
('laravel-cache-e1752a902116d9bccc1731bab4f8351f', 'i:5;', 1796805567),
('laravel-cache-e1752a902116d9bccc1731bab4f8351f:timer', 'i:1796805567;', 1796805567),
('laravel-cache-e3f46fb21aa65cf5749a6f308d8cc40f', 'i:1;', 1796773128),
('laravel-cache-e3f46fb21aa65cf5749a6f308d8cc40f:timer', 'i:1796773128;', 1796773128),
('laravel-cache-e4749b28a6ab176d9ca9bb1c76ec088c', 'i:1;', 1796490548),
('laravel-cache-e4749b28a6ab176d9ca9bb1c76ec088c:timer', 'i:1796490548;', 1796490548),
('laravel-cache-e55f65d183aa3e6741b1a22bac70595b', 'i:1;', 1796795353),
('laravel-cache-e55f65d183aa3e6741b1a22bac70595b:timer', 'i:1796795353;', 1796795353),
('laravel-cache-e7c60b809e55b73db502a4e69ce9e357', 'i:1;', 1796527336),
('laravel-cache-e7c60b809e55b73db502a4e69ce9e357:timer', 'i:1796527336;', 1796527336),
('laravel-cache-e85d8f3106f8e614c01b85b697fb8fc9', 'i:2;', 1796711680),
('laravel-cache-e85d8f3106f8e614c01b85b697fb8fc9:timer', 'i:1796711680;', 1796711680),
('laravel-cache-e96d94100104c8553ff912d1eaeded66', 'i:1;', 1796483493),
('laravel-cache-e96d94100104c8553ff912d1eaeded66:timer', 'i:1796483493;', 1796483493),
('laravel-cache-ebea52d52ee9966412e616ed4f1b501f', 'i:1;', 1796703017),
('laravel-cache-ebea52d52ee9966412e616ed4f1b501f:timer', 'i:1796703017;', 1796703017),
('laravel-cache-eec6e7da9f4af2e498e5dd3aebb634ec', 'i:1;', 1796740209),
('laravel-cache-eec6e7da9f4af2e498e5dd3aebb634ec:timer', 'i:1796740209;', 1796740209),
('laravel-cache-efb84c6e34df6ae55c50f34ec2127a11', 'i:1;', 1796752204),
('laravel-cache-efb84c6e34df6ae55c50f34ec2127a11:timer', 'i:1796752204;', 1796752204),
('laravel-cache-email_otp_session_otp_0c487517a9b3de370662a0ec3263bf09', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0101\";s:8:\"user_nik\";s:16:\"3179093398983928\";s:5:\"email\";s:21:\"jakesim0067@gmail.com\";s:8:\"otp_code\";s:6:\"189012\";s:10:\"expires_at\";i:1796681733;}', 1796681763),
('laravel-cache-email_otp_session_otp_11186cc4d852d3c20ab8d498e453589c', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0101\";s:8:\"user_nik\";s:16:\"3179093398983928\";s:5:\"email\";s:21:\"jakesim0067@gmail.com\";s:8:\"otp_code\";s:6:\"889875\";s:10:\"expires_at\";i:1796780263;}', 1796780293),
('laravel-cache-email_otp_session_otp_1df87ab1089803de4ef705ce34a3dd15', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0126\";s:8:\"user_nik\";s:16:\"3312345678901234\";s:5:\"email\";s:19:\"nunablade@gmail.com\";s:8:\"otp_code\";s:6:\"889509\";s:10:\"expires_at\";i:1796793237;}', 1796793267),
('laravel-cache-email_otp_session_otp_3307be0bd1e249c96ac7b609159efff7', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0109\";s:8:\"user_nik\";s:16:\"1234567891011121\";s:5:\"email\";s:15:\"michi@gmail.com\";s:8:\"otp_code\";s:6:\"504198\";s:10:\"expires_at\";i:1796473350;}', 1796473380),
('laravel-cache-email_otp_session_otp_3c6d05934ad1725172234d8ed0ec0953', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0101\";s:8:\"user_nik\";s:16:\"3179093398983928\";s:5:\"email\";s:21:\"jakesim0067@gmail.com\";s:8:\"otp_code\";s:6:\"189808\";s:10:\"expires_at\";i:1796393645;}', 1796393675),
('laravel-cache-email_otp_session_otp_3f8ec6c8e731166a32f4f60ccb2feebc', 'a:5:{s:7:\"user_id\";s:11:\"USR-DOC-001\";s:8:\"user_nik\";s:16:\"3372011205820001\";s:5:\"email\";s:18:\"dr.andi@kliniku.id\";s:8:\"otp_code\";s:6:\"298626\";s:10:\"expires_at\";i:1796547748;}', 1796547778),
('laravel-cache-email_otp_session_otp_3f97fe87e3fbcc2728be93064d088e55', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0101\";s:8:\"user_nik\";s:16:\"3179093398983928\";s:5:\"email\";s:21:\"jakesim0067@gmail.com\";s:8:\"otp_code\";s:6:\"251936\";s:10:\"expires_at\";i:1796200020;}', 1796200050),
('laravel-cache-email_otp_session_otp_5f4b6a72403d839ffba3c48872669783', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0123\";s:8:\"user_nik\";s:16:\"1231231231231231\";s:5:\"email\";s:33:\"muhammadfaizniwansyah23@gmail.com\";s:8:\"otp_code\";s:6:\"896498\";s:10:\"expires_at\";i:1796867214;}', 1796867244),
('laravel-cache-email_otp_session_otp_6c08af9d96f00b9fd67f0dc13eb4ad14', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0130\";s:8:\"user_nik\";s:16:\"3321445561237896\";s:5:\"email\";s:19:\"tsragen58@gmail.com\";s:8:\"otp_code\";s:6:\"112902\";s:10:\"expires_at\";i:1796787089;}', 1796787119),
('laravel-cache-email_otp_session_otp_9488405b6af2589294bec6c2b3a8ad52', 'a:6:{s:7:\"user_id\";s:11:\"USR-ADM-001\";s:8:\"user_nik\";s:16:\"3372045508950001\";s:5:\"email\";s:26:\"rinawijayanti771@gmail.com\";s:8:\"otp_code\";s:6:\"578846\";s:10:\"expires_at\";i:1796201107;s:15:\"failed_attempts\";i:4;}', 1796201107),
('laravel-cache-email_otp_session_otp_95491f607d96f855e70a3bbc1ce1c038', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0101\";s:8:\"user_nik\";s:16:\"3179093398983928\";s:5:\"email\";s:21:\"jakesim0067@gmail.com\";s:8:\"otp_code\";s:6:\"282143\";s:10:\"expires_at\";i:1796681633;}', 1796681663),
('laravel-cache-email_otp_session_otp_9b12151e57b607b92d654dc50e6067a3', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0123\";s:8:\"user_nik\";s:16:\"1231231231231231\";s:5:\"email\";s:33:\"muhammadfaizniwansyah23@gmail.com\";s:8:\"otp_code\";s:6:\"472530\";s:10:\"expires_at\";i:1796867145;}', 1796867175),
('laravel-cache-email_otp_session_otp_b131cbf9adf3db7b4a53a64010199341', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0123\";s:8:\"user_nik\";s:16:\"1231231231231231\";s:5:\"email\";s:33:\"muhammadfaizniwansyah23@gmail.com\";s:8:\"otp_code\";s:6:\"128127\";s:10:\"expires_at\";i:1796867160;}', 1796867191),
('laravel-cache-email_otp_session_otp_b4a5f1879e97f445284067fb358c4a57', 'a:5:{s:7:\"user_id\";s:11:\"USR-ADM-001\";s:8:\"user_nik\";s:16:\"3372045508950001\";s:5:\"email\";s:26:\"rinawijayanti771@gmail.com\";s:8:\"otp_code\";s:6:\"607610\";s:10:\"expires_at\";i:1796752434;}', 1796752464),
('laravel-cache-email_otp_session_otp_b53dbd225e09251b1f50a1e62fd6cad9', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0123\";s:8:\"user_nik\";s:16:\"1231231231231231\";s:5:\"email\";s:33:\"muhammadfaizniwansyah23@gmail.com\";s:8:\"otp_code\";s:6:\"694796\";s:10:\"expires_at\";i:1796867124;}', 1796867154),
('laravel-cache-email_otp_session_otp_bcdcc3fbd5d04b344fbaaecda9ca26cf', 'a:5:{s:7:\"user_id\";s:11:\"USR-ADM-001\";s:8:\"user_nik\";s:16:\"3372045508950001\";s:5:\"email\";s:26:\"rinawijayanti771@gmail.com\";s:8:\"otp_code\";s:6:\"669580\";s:10:\"expires_at\";i:1796749098;}', 1796749128),
('laravel-cache-email_otp_session_otp_c3475695e4e6bfa41f90e9032cec1bc5', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0123\";s:8:\"user_nik\";s:16:\"1231231231231231\";s:5:\"email\";s:33:\"muhammadfaizniwansyah23@gmail.com\";s:8:\"otp_code\";s:6:\"542868\";s:10:\"expires_at\";i:1796867199;}', 1796867229),
('laravel-cache-email_otp_session_otp_c981935a11560b6bb022d63796d6b254', 'a:5:{s:7:\"user_id\";s:11:\"USR-DOC-004\";s:8:\"user_nik\";s:16:\"3372046207850004\";s:5:\"email\";s:25:\"ratnakartika134@gmail.com\";s:8:\"otp_code\";s:6:\"763038\";s:10:\"expires_at\";i:1796772348;}', 1796772378),
('laravel-cache-email_otp_session_otp_d46455c3a64b285c0f80cb83893d0457', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0111\";s:8:\"user_nik\";s:16:\"1234567890123456\";s:5:\"email\";s:23:\"hapussekarang@gmail.com\";s:8:\"otp_code\";s:6:\"605073\";s:10:\"expires_at\";i:1796703515;}', 1796703545),
('laravel-cache-email_otp_session_otp_d7a48265645b23f25519a848568fa941', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0123\";s:8:\"user_nik\";s:16:\"1231231231231231\";s:5:\"email\";s:33:\"muhammadfaizniwansyah23@gmail.com\";s:8:\"otp_code\";s:6:\"404073\";s:10:\"expires_at\";i:1796867184;}', 1796867214),
('laravel-cache-email_otp_session_otp_dd9accc1e1ad34ec4f1906fab42efdbe', 'a:5:{s:7:\"user_id\";s:11:\"USR-ADM-001\";s:8:\"user_nik\";s:16:\"3372045508950001\";s:5:\"email\";s:26:\"rinawijayanti771@gmail.com\";s:8:\"otp_code\";s:6:\"895433\";s:10:\"expires_at\";i:1796792388;}', 1796792418),
('laravel-cache-email_otp_session_otp_eb8880668392acd8555765041bcc2423', 'a:6:{s:7:\"user_id\";s:11:\"USR-DOC-004\";s:8:\"user_nik\";s:16:\"3372046207850004\";s:5:\"email\";s:25:\"ratnakartika134@gmail.com\";s:8:\"otp_code\";s:6:\"461850\";s:10:\"expires_at\";i:1796379221;s:15:\"failed_attempts\";i:3;}', 1796379221),
('laravel-cache-email_otp_session_otp_f54ea79fe232b7d673aeb5351dedf7e5', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0123\";s:8:\"user_nik\";s:16:\"1231231231231231\";s:5:\"email\";s:33:\"muhammadfaizniwansyah23@gmail.com\";s:8:\"otp_code\";s:6:\"489654\";s:10:\"expires_at\";i:1796867173;}', 1796867203),
('laravel-cache-email_otp_session_otp_f5f48e39b0b343f12e81bf81f2e8149e', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0102\";s:8:\"user_nik\";s:16:\"3312145601050003\";s:5:\"email\";s:22:\"rararungseng@gmail.com\";s:8:\"otp_code\";s:6:\"350235\";s:10:\"expires_at\";i:1796393280;}', 1796393310),
('laravel-cache-email_otp_session_otp_fef7ee3776b055c00e9d05c5082d5ccf', 'a:5:{s:7:\"user_id\";s:11:\"USR-ADM-001\";s:8:\"user_nik\";s:16:\"3372045508950001\";s:5:\"email\";s:26:\"rinawijayanti771@gmail.com\";s:8:\"otp_code\";s:6:\"189883\";s:10:\"expires_at\";i:1796747684;}', 1796747714),
('laravel-cache-f1eea1bc91b56874450d858fadb65ddc', 'i:8;', 1796215417),
('laravel-cache-f1eea1bc91b56874450d858fadb65ddc:timer', 'i:1796215417;', 1796215417),
('laravel-cache-f2951efe14a39216e68514134a294bf8', 'i:1;', 1796771878),
('laravel-cache-f2951efe14a39216e68514134a294bf8:timer', 'i:1796771878;', 1796771878),
('laravel-cache-f4b19876a5620f61b730f929a52c6c6a', 'i:3;', 1796742187),
('laravel-cache-f4b19876a5620f61b730f929a52c6c6a:timer', 'i:1796742187;', 1796742187),
('laravel-cache-f7c072fbcdc398b70b3e6c313ecf4312', 'i:4;', 1796493406),
('laravel-cache-f7c072fbcdc398b70b3e6c313ecf4312:timer', 'i:1796493406;', 1796493406),
('laravel-cache-f8bbe394dcbd6470c0eee86dec47e08d', 'i:2;', 1796483781),
('laravel-cache-f8bbe394dcbd6470c0eee86dec47e08d:timer', 'i:1796483781;', 1796483781),
('laravel-cache-fd1a3e6265fd49c4d84db75b7f102789', 'i:1;', 1796792996),
('laravel-cache-fd1a3e6265fd49c4d84db75b7f102789:timer', 'i:1796792996;', 1796792996),
('laravel-cache-fdbcec8cb148e2c7024ba57ffbb5a910', 'i:6;', 1796469167),
('laravel-cache-fdbcec8cb148e2c7024ba57ffbb5a910:timer', 'i:1796469167;', 1796469167),
('laravel-cache-password_reset_session_rst_170082a9bf708d2231a7071442e4cfec', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0101\";s:5:\"email\";s:21:\"jakesim0067@gmail.com\";s:8:\"otp_code\";s:6:\"829122\";s:10:\"expires_at\";i:1796681698;s:15:\"failed_attempts\";i:0;}', 1796681728),
('laravel-cache-password_reset_session_rst_831f54b4a3cdc89463a670dfca8ce9b9', 'a:5:{s:7:\"user_id\";s:12:\"USR-PAS-0101\";s:5:\"email\";s:21:\"jakesim0067@gmail.com\";s:8:\"otp_code\";s:6:\"658770\";s:10:\"expires_at\";i:1796681660;s:15:\"failed_attempts\";i:0;}', 1796681690);

-- --------------------------------------------------------

--
-- Table structure for table `cache_locks`
--

CREATE TABLE `cache_locks` (
  `key` varchar(255) NOT NULL,
  `owner` varchar(255) NOT NULL,
  `expiration` bigint(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `dokter`
--

CREATE TABLE `dokter` (
  `dokter_user_id` varchar(20) NOT NULL,
  `dokter_nip` varchar(30) DEFAULT NULL,
  `dokter_role` enum('dokter','staf','pasien') NOT NULL DEFAULT 'dokter',
  `dokter_spesialisasi` varchar(100) DEFAULT NULL,
  `dokter_sip` varchar(50) NOT NULL,
  `dokter_kuotaharian` smallint(5) UNSIGNED NOT NULL DEFAULT 25,
  `dokter_poli_id` tinyint(3) UNSIGNED NOT NULL
) ;

--
-- Dumping data for table `dokter`
--

INSERT INTO `dokter` (`dokter_user_id`, `dokter_nip`, `dokter_role`, `dokter_spesialisasi`, `dokter_sip`, `dokter_kuotaharian`, `dokter_poli_id`) VALUES
('USR-DOC-001', NULL, 'dokter', 'Penyakit Dalam', '503/SIP.01/DKS/2023', 25, 1),
('USR-DOC-002', NULL, 'dokter', 'Gigi & Mulut', '503/SIP.02/DKS/2024', 25, 4),
('USR-DOC-003', NULL, 'dokter', 'Kesehatan Anak', '503/SIP.03/DKS/2022', 25, 3),
('USR-DOC-004', NULL, 'dokter', 'Kandungan & Kebidanan', '503/SIP.04/DKS/2023', 25, 5),
('USR-DOC-005', NULL, 'dokter', 'Geriatri (Lansia)', '503/SIP.05/DKS/2024', 25, 2);

-- --------------------------------------------------------

--
-- Table structure for table `failed_jobs`
--

CREATE TABLE `failed_jobs` (
  `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT,
  `uuid` varchar(255) NOT NULL,
  `connection` varchar(255) NOT NULL,
  `queue` varchar(255) NOT NULL,
  `payload` longtext NOT NULL,
  `exception` longtext NOT NULL,
  `failed_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `jadwal`
--

CREATE TABLE `jadwal` (
  `jadwal_id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `jadwal_dokter_user_id` varchar(20) NOT NULL,
  `jadwal_hari` tinyint(3) UNSIGNED NOT NULL,
  `jadwal_jammulai` time NOT NULL,
  `jadwal_jamselesai` time NOT NULL,
  `jadwal_kuota` smallint(5) UNSIGNED NOT NULL DEFAULT 25,
  `jadwal_status` enum('aktif','cuti','tutup') NOT NULL DEFAULT 'aktif',
  `jadwal_keterangan_cuti` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`jadwal_id`)
) ;

--
-- Dumping data for table `jadwal`
--

INSERT INTO `jadwal` (`jadwal_id`, `jadwal_dokter_user_id`, `jadwal_hari`, `jadwal_jammulai`, `jadwal_jamselesai`, `jadwal_kuota`, `jadwal_status`, `jadwal_keterangan_cuti`) VALUES
(2, 'USR-DOC-001', 2, '08:00:00', '12:00:00', 25, 'aktif', NULL),
(3, 'USR-DOC-001', 3, '08:00:00', '12:00:00', 25, 'aktif', NULL),
(4, 'USR-DOC-001', 4, '08:00:00', '12:00:00', 25, 'aktif', NULL),
(5, 'USR-DOC-001', 5, '08:00:00', '12:00:00', 25, 'aktif', NULL),
(6, 'USR-DOC-002', 1, '13:00:00', '17:00:00', 25, 'cuti', 'mau drakoran'),
(7, 'USR-DOC-002', 2, '13:00:00', '17:00:00', 25, 'aktif', NULL),
(8, 'USR-DOC-002', 3, '13:00:00', '17:00:00', 25, 'aktif', NULL),
(9, 'USR-DOC-002', 4, '13:00:00', '17:00:00', 25, 'aktif', NULL),
(10, 'USR-DOC-003', 1, '08:00:00', '12:00:00', 1, 'aktif', NULL),
(11, 'USR-DOC-003', 3, '08:00:00', '12:00:00', 25, 'aktif', NULL),
(12, 'USR-DOC-003', 5, '08:00:00', '12:00:00', 25, 'aktif', NULL),
(13, 'USR-DOC-004', 2, '08:00:00', '12:00:00', 25, 'aktif', NULL),
(14, 'USR-DOC-004', 4, '08:00:00', '12:00:00', 25, 'aktif', NULL),
(15, 'USR-DOC-004', 6, '08:00:00', '12:00:00', 25, 'aktif', NULL),
(16, 'USR-DOC-005', 1, '13:00:00', '17:00:00', 29, 'aktif', NULL),
(17, 'USR-DOC-005', 2, '13:00:00', '17:00:00', 25, 'aktif', NULL),
(18, 'USR-DOC-005', 3, '13:00:00', '17:00:00', 25, 'aktif', NULL),
(19, 'USR-DOC-005', 4, '13:00:00', '17:00:00', 25, 'aktif', NULL),
(20, 'USR-DOC-005', 5, '13:00:00', '17:00:00', 25, 'aktif', NULL),
(24, 'USR-DOC-003', 2, '12:00:00', '17:00:00', 10, 'aktif', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `jobs`
--

CREATE TABLE `jobs` (
  `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT,
  `queue` varchar(255) NOT NULL,
  `payload` longtext NOT NULL,
  `attempts` smallint(5) UNSIGNED NOT NULL,
  `reserved_at` int(10) UNSIGNED DEFAULT NULL,
  `available_at` int(10) UNSIGNED NOT NULL,
  `created_at` int(10) UNSIGNED NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `job_batches`
--

CREATE TABLE `job_batches` (
  `id` varchar(255) NOT NULL,
  `name` varchar(255) NOT NULL,
  `total_jobs` int(11) NOT NULL,
  `pending_jobs` int(11) NOT NULL,
  `failed_jobs` int(11) NOT NULL,
  `failed_job_ids` longtext NOT NULL,
  `options` mediumtext DEFAULT NULL,
  `cancelled_at` int(11) DEFAULT NULL,
  `created_at` int(11) NOT NULL,
  `finished_at` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `migrations`
--

CREATE TABLE `migrations` (
  `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  `migration` varchar(255) NOT NULL,
  `batch` int(11) NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `migrations`
--

INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES
(1, '0001_01_01_000000_create_users_table', 1),
(2, '0001_01_01_000001_create_cache_table', 1),
(3, '0001_01_01_000002_create_jobs_table', 1),
(4, '2026_11_21_000001_create_poli_table', 1),
(5, '2026_11_21_000002_create_user_table', 1),
(6, '2026_11_21_000003_create_dokter_table', 1),
(7, '2026_11_21_000004_create_staf_table', 1),
(8, '2026_11_21_000005_create_pasien_table', 1),
(9, '2026_11_21_000006_create_jadwal_table', 1),
(10, '2026_11_24_000001_update_jadwal_add_kuota_and_status', 1),
(11, '2026_11_24_000002_create_antrean_table', 1),
(12, '2026_11_24_000003_create_rekam_medis_table', 1),
(13, '2026_11_29_000001_add_nip_cuti_and_catatan_dokter', 1);

-- --------------------------------------------------------

--
-- Table structure for table `pasien`
--

CREATE TABLE `pasien` (
  `pasien_user_id` varchar(20) NOT NULL,
  `pasien_role` enum('dokter','staf','pasien') NOT NULL DEFAULT 'pasien',
  `pasien_norm` varchar(20) NOT NULL,
  `pasien_jeniskelamin` enum('Laki-laki','Perempuan') NOT NULL,
  `pasien_tgllahir` date NOT NULL,
  `pasien_alamat` varchar(255) NOT NULL,
  `pasien_nobpjs` char(13) DEFAULT NULL,
  `pasien_goldarah` enum('A','B','AB','O') DEFAULT NULL,
  `pasien_alergiobat` varchar(255) DEFAULT NULL,
  `pasien_poli_id` tinyint(3) UNSIGNED DEFAULT NULL
) ;

--
-- Dumping data for table `pasien`
--

INSERT INTO `pasien` (`pasien_user_id`, `pasien_role`, `pasien_norm`, `pasien_jeniskelamin`, `pasien_tgllahir`, `pasien_alamat`, `pasien_nobpjs`, `pasien_goldarah`, `pasien_alergiobat`, `pasien_poli_id`) VALUES
('USR-PAS-0001', 'pasien', 'RM-2026-0001', 'Laki-laki', '2025-12-09', 'Jl. Ki Hajar Dewantara No. 23, Palur, Karanganyar', '0001136505587', 'O', NULL, 3),
('USR-PAS-0002', 'pasien', 'RM-2026-0002', 'Perempuan', '2016-01-18', 'Jl. Veteran Pasarkliwon No. 72, Jebres, Surakarta', '0007110082321', 'B', NULL, 3),
('USR-PAS-0003', 'pasien', 'RM-2026-0003', 'Laki-laki', '2024-02-13', 'Jl. Kapten Mulyadi No. 12, Colomadu, Karanganyar', '0003303082117', 'AB', NULL, 3),
('USR-PAS-0004', 'pasien', 'RM-2026-0004', 'Perempuan', '2015-10-28', 'Jl. Slamet Riyadi No. 59, Serengan, Surakarta', '0005231494220', 'B', NULL, 3),
('USR-PAS-0005', 'pasien', 'RM-2026-0005', 'Laki-laki', '2019-05-15', 'Jl. Ir. Sutami No. 69, Banjarsari, Surakarta', '0004131575764', 'A', 'Sulfonamida', 3),
('USR-PAS-0006', 'pasien', 'RM-2026-0006', 'Perempuan', '2015-12-18', 'Jl. Slamet Riyadi No. 81, Palur, Karanganyar', '0002149938334', 'A', 'Ibuprofen', 3),
('USR-PAS-0007', 'pasien', 'RM-2026-0007', 'Laki-laki', '2022-11-16', 'Jl. Veteran No. 64, Serengan, Surakarta', '0007801222128', 'B', NULL, 3),
('USR-PAS-0008', 'pasien', 'RM-2026-0008', 'Perempuan', '2018-02-25', 'Jl. Veteran No. 109, Banjarsari, Surakarta', '0006947530309', 'O', 'Sulfonamida', 3),
('USR-PAS-0009', 'pasien', 'RM-2026-0009', 'Laki-laki', '2017-01-22', 'Jl. Ahmad Yani No. 29, Serengan, Surakarta', '0002867302554', 'AB', NULL, 3),
('USR-PAS-0010', 'pasien', 'RM-2026-0010', 'Perempuan', '2017-03-17', 'Jl. Brigjen Slamet Riyadi No. 51, Laweyan, Surakarta', '0004944899549', 'O', 'Penisilin', 3),
('USR-PAS-0011', 'pasien', 'RM-2026-0011', 'Laki-laki', '2024-06-27', 'Jl. Brigjen Slamet Riyadi No. 21, Banjarsari, Surakarta', '0008438486479', 'B', NULL, 3),
('USR-PAS-0012', 'pasien', 'RM-2026-0012', 'Perempuan', '2023-03-22', 'Jl. Brigjen Slamet Riyadi No. 109, Pasar Kliwon, Surakarta', '0003962958940', 'A', NULL, 3),
('USR-PAS-0013', 'pasien', 'RM-2026-0013', 'Laki-laki', '2018-09-15', 'Jl. Ahmad Yani No. 6, Pasar Kliwon, Surakarta', '0003527331058', 'O', NULL, 3),
('USR-PAS-0014', 'pasien', 'RM-2026-0014', 'Perempuan', '2022-02-02', 'Jl. Kapten Mulyadi No. 125, Pasar Kliwon, Surakarta', '0003315992115', 'A', 'Ibuprofen', 3),
('USR-PAS-0015', 'pasien', 'RM-2026-0015', 'Laki-laki', '2022-08-26', 'Jl. Kolonel Sugiyono No. 91, Palur, Karanganyar', '0007060638140', 'B', NULL, 3),
('USR-PAS-0016', 'pasien', 'RM-2026-0016', 'Perempuan', '2005-07-24', 'Jl. Ir. Sutami No. 138, Colomadu, Karanganyar', '0005897045684', 'A', NULL, 5),
('USR-PAS-0017', 'pasien', 'RM-2026-0017', 'Laki-laki', '2004-09-04', 'Jl. Ir. Sutami No. 43, Palur, Karanganyar', '0007380780055', 'A', 'Amoksisilin', 1),
('USR-PAS-0018', 'pasien', 'RM-2026-0018', 'Perempuan', '2001-07-01', 'Jl. Kolonel Sugiyono No. 143, Colomadu, Karanganyar', '0001664847319', 'B', NULL, 5),
('USR-PAS-0019', 'pasien', 'RM-2026-0019', 'Laki-laki', '2005-06-02', 'Jl. Veteran No. 15, Banjarsari, Surakarta', '0004656488400', 'O', 'Ibuprofen', 4),
('USR-PAS-0020', 'pasien', 'RM-2026-0020', 'Perempuan', '1994-02-19', 'Jl. Kolonel Sugiyono No. 150, Kartasura, Sukoharjo', '0009309500117', 'A', 'Penisilin', 5),
('USR-PAS-0021', 'pasien', 'RM-2026-0021', 'Laki-laki', '1983-11-21', 'Jl. Slamet Riyadi No. 118, Banjarsari, Surakarta', '0009904586976', 'A', 'Aspirin', 1),
('USR-PAS-0022', 'pasien', 'RM-2026-0022', 'Perempuan', '1995-02-08', 'Jl. Ki Hajar Dewantara No. 78, Jebres, Surakarta', '0007676965974', 'A', NULL, 5),
('USR-PAS-0023', 'pasien', 'RM-2026-0023', 'Laki-laki', '1992-02-24', 'Jl. Brigjen Slamet Riyadi No. 54, Kartasura, Sukoharjo', '0007393195616', 'B', NULL, 1),
('USR-PAS-0024', 'pasien', 'RM-2026-0024', 'Perempuan', '1998-01-01', 'Jl. Veteran No. 114, Palur, Karanganyar', '0003409076656', 'O', NULL, 5),
('USR-PAS-0025', 'pasien', 'RM-2026-0025', 'Laki-laki', '2006-10-18', 'Jl. Kapten Mulyadi No. 94, Jebres, Surakarta', '0009155819200', 'A', NULL, 1),
('USR-PAS-0026', 'pasien', 'RM-2026-0026', 'Perempuan', '1986-07-20', 'Jl. Kolonel Sugiyono No. 7, Laweyan, Surakarta', '0009292791081', 'B', NULL, 4),
('USR-PAS-0027', 'pasien', 'RM-2026-0027', 'Laki-laki', '2002-01-28', 'Jl. Ahmad Yani No. 79, Pasar Kliwon, Surakarta', '0001957449367', 'A', NULL, 1),
('USR-PAS-0028', 'pasien', 'RM-2026-0028', 'Perempuan', '1991-05-12', 'Jl. Ahmad Yani No. 8, Banjarsari, Surakarta', '0002121910732', 'O', NULL, 1),
('USR-PAS-0029', 'pasien', 'RM-2026-0029', 'Laki-laki', '1981-12-26', 'Jl. Urip Sumoharjo No. 99, Pasar Kliwon, Surakarta', '0002094024844', 'A', 'Amoksisilin', 1),
('USR-PAS-0030', 'pasien', 'RM-2026-0030', 'Perempuan', '1996-07-03', 'Jl. Kapten Mulyadi No. 130, Serengan, Surakarta', '0008159250505', 'B', 'Amoksisilin', 1),
('USR-PAS-0031', 'pasien', 'RM-2026-0031', 'Laki-laki', '2000-07-22', 'Jl. Kapten Mulyadi No. 104, Jebres, Surakarta', '0006600100279', 'A', 'Amoksisilin', 1),
('USR-PAS-0032', 'pasien', 'RM-2026-0032', 'Perempuan', '1988-08-15', 'Jl. Urip Sumoharjo No. 73, Kartasura, Sukoharjo', '0002333241445', 'B', NULL, 1),
('USR-PAS-0033', 'pasien', 'RM-2026-0033', 'Laki-laki', '2006-08-20', 'Jl. Brigjen Slamet Riyadi No. 50, Palur, Karanganyar', '0007418301077', 'A', NULL, 1),
('USR-PAS-0034', 'pasien', 'RM-2026-0034', 'Perempuan', '2002-04-06', 'Jl. Ir. Sutami No. 32, Colomadu, Karanganyar', '0008995059760', 'AB', NULL, 1),
('USR-PAS-0035', 'pasien', 'RM-2026-0035', 'Laki-laki', '1991-08-21', 'Jl. Kapten Mulyadi No. 61, Serengan, Surakarta', '0006737421496', 'O', NULL, 4),
('USR-PAS-0036', 'pasien', 'RM-2026-0036', 'Perempuan', '1994-12-05', 'Jl. Ahmad Yani No. 139, Colomadu, Karanganyar', '0002785736751', 'A', 'Amoksisilin', 1),
('USR-PAS-0037', 'pasien', 'RM-2026-0037', 'Laki-laki', '2007-07-16', 'Jl. Kolonel Sugiyono No. 138, Pasar Kliwon, Surakarta', '0003096929657', 'B', 'Amoksisilin', 4),
('USR-PAS-0038', 'pasien', 'RM-2026-0038', 'Perempuan', '1984-11-22', 'Jl. Brigjen Slamet Riyadi No. 137, Jebres, Surakarta', '0009190197115', 'O', 'Ibuprofen', 1),
('USR-PAS-0039', 'pasien', 'RM-2026-0039', 'Laki-laki', '2003-07-05', 'Jl. Kolonel Sugiyono No. 84, Pasar Kliwon, Surakarta', '0007247886041', 'B', 'Amoksisilin', 4),
('USR-PAS-0040', 'pasien', 'RM-2026-0040', 'Perempuan', '1992-08-01', 'Jl. Urip Sumoharjo No. 11, Jebres, Surakarta', '0005078551333', 'A', NULL, 1),
('USR-PAS-0041', 'pasien', 'RM-2026-0041', 'Laki-laki', '1993-08-22', 'Jl. Ahmad Yani No. 43, Banjarsari, Surakarta', '0002335901990', 'O', NULL, 1),
('USR-PAS-0042', 'pasien', 'RM-2026-0042', 'Perempuan', '1984-12-07', 'Jl. Brigjen Slamet Riyadi No. 31, Jebres, Surakarta', '0002591589823', 'O', 'Penisilin', 1),
('USR-PAS-0043', 'pasien', 'RM-2026-0043', 'Laki-laki', '1977-07-12', 'Jl. Ki Hajar Dewantara No. 70, Colomadu, Karanganyar', '0007291584955', 'B', 'Ibuprofen', 1),
('USR-PAS-0044', 'pasien', 'RM-2026-0044', 'Perempuan', '1993-05-15', 'Jl. Kolonel Sugiyono No. 87, Jebres, Surakarta', '0002395925222', 'AB', NULL, 1),
('USR-PAS-0045', 'pasien', 'RM-2026-0045', 'Laki-laki', '1987-10-23', 'Jl. Urip Sumoharjo No. 62, Palur, Karanganyar', '0004256292393', 'A', 'Sulfonamida', 1),
('USR-PAS-0046', 'pasien', 'RM-2026-0046', 'Perempuan', '1980-02-10', 'Jl. Kapten Mulyadi No. 149, Kartasura, Sukoharjo', '0007575259637', 'AB', 'Aspirin', 1),
('USR-PAS-0047', 'pasien', 'RM-2026-0047', 'Laki-laki', '1979-05-09', 'Jl. Ahmad Yani No. 31, Laweyan, Surakarta', '0001822662216', 'A', 'Sulfonamida', 1),
('USR-PAS-0048', 'pasien', 'RM-2026-0048', 'Perempuan', '1990-04-10', 'Jl. Slamet Riyadi No. 137, Laweyan, Surakarta', '0002178158203', 'O', 'Aspirin', 1),
('USR-PAS-0049', 'pasien', 'RM-2026-0049', 'Laki-laki', '1977-01-19', 'Jl. Ahmad Yani No. 48, Jebres, Surakarta', '0008996039244', 'O', NULL, 1),
('USR-PAS-0050', 'pasien', 'RM-2026-0050', 'Perempuan', '2004-11-22', 'Jl. Kapten Mulyadi No. 22, Pasar Kliwon, Surakarta', '0008578226896', 'O', 'Ibuprofen', 4),
('USR-PAS-0051', 'pasien', 'RM-2026-0051', 'Laki-laki', '1994-07-15', 'Jl. Kapten Mulyadi No. 146, Jebres, Surakarta', '0004178659381', 'B', NULL, 4),
('USR-PAS-0052', 'pasien', 'RM-2026-0052', 'Perempuan', '1992-02-06', 'Jl. Veteran No. 1, Palur, Karanganyar', '0007845366946', 'B', NULL, 4),
('USR-PAS-0053', 'pasien', 'RM-2026-0053', 'Laki-laki', '1990-08-03', 'Jl. Ir. Sutami No. 109, Banjarsari, Surakarta', '0003338877621', 'A', NULL, 4),
('USR-PAS-0054', 'pasien', 'RM-2026-0054', 'Perempuan', '1999-01-06', 'Jl. Veteran Pasarkliwon No. 78, Palur, Karanganyar', '0009343730920', 'O', 'Aspirin', 1),
('USR-PAS-0055', 'pasien', 'RM-2026-0055', 'Laki-laki', '2003-01-14', 'Jl. Ir. Sutami No. 148, Jebres, Surakarta', '0004248149900', 'AB', 'Aspirin', 4),
('USR-PAS-0056', 'pasien', 'RM-2026-0056', 'Perempuan', '1991-10-14', 'Jl. Kolonel Sugiyono No. 86, Kartasura, Sukoharjo', '0003878201524', 'B', NULL, 1),
('USR-PAS-0057', 'pasien', 'RM-2026-0057', 'Laki-laki', '1977-11-13', 'Jl. Ahmad Yani No. 65, Kartasura, Sukoharjo', '0008613035386', 'B', 'Aspirin', 1),
('USR-PAS-0058', 'pasien', 'RM-2026-0058', 'Perempuan', '1979-01-07', 'Jl. Veteran Pasarkliwon No. 14, Pasar Kliwon, Surakarta', '0006532043071', 'A', 'Sulfonamida', 1),
('USR-PAS-0059', 'pasien', 'RM-2026-0059', 'Laki-laki', '1993-03-10', 'Jl. Urip Sumoharjo No. 58, Banjarsari, Surakarta', '0004574027737', 'AB', NULL, 4),
('USR-PAS-0060', 'pasien', 'RM-2026-0060', 'Perempuan', '1982-08-08', 'Jl. Brigjen Slamet Riyadi No. 131, Laweyan, Surakarta', '0004710967433', 'B', 'Amoksisilin', 1),
('USR-PAS-0061', 'pasien', 'RM-2026-0061', 'Laki-laki', '1991-05-24', 'Jl. Ki Hajar Dewantara No. 124, Kartasura, Sukoharjo', '0006915072151', 'B', NULL, 1),
('USR-PAS-0062', 'pasien', 'RM-2026-0062', 'Perempuan', '1984-07-02', 'Jl. Kolonel Sugiyono No. 39, Colomadu, Karanganyar', '0005143889422', 'A', 'Aspirin', 1),
('USR-PAS-0063', 'pasien', 'RM-2026-0063', 'Laki-laki', '2002-02-17', 'Jl. Kolonel Sugiyono No. 40, Banjarsari, Surakarta', '0009457665185', 'B', 'Ibuprofen', 1),
('USR-PAS-0064', 'pasien', 'RM-2026-0064', 'Perempuan', '2003-11-28', 'Jl. Veteran Pasarkliwon No. 139, Jebres, Surakarta', '0003651968205', 'A', NULL, 1),
('USR-PAS-0065', 'pasien', 'RM-2026-0065', 'Laki-laki', '1981-11-23', 'Jl. Slamet Riyadi No. 12, Kartasura, Sukoharjo', '0004419410162', 'B', 'Penisilin', 1),
('USR-PAS-0066', 'pasien', 'RM-2026-0066', 'Perempuan', '1999-09-14', 'Jl. Urip Sumoharjo No. 98, Pasar Kliwon, Surakarta', '0003504640817', 'A', 'Sulfonamida', 1),
('USR-PAS-0067', 'pasien', 'RM-2026-0067', 'Laki-laki', '1979-11-01', 'Jl. Veteran No. 19, Colomadu, Karanganyar', '0009354723429', 'O', NULL, 1),
('USR-PAS-0068', 'pasien', 'RM-2026-0068', 'Perempuan', '1992-05-07', 'Jl. Kolonel Sugiyono No. 147, Kartasura, Sukoharjo', '0007763765757', 'A', NULL, 1),
('USR-PAS-0069', 'pasien', 'RM-2026-0069', 'Laki-laki', '1991-10-28', 'Jl. Brigjen Slamet Riyadi No. 91, Pasar Kliwon, Surakarta', '0003734252963', 'O', NULL, 1),
('USR-PAS-0070', 'pasien', 'RM-2026-0070', 'Perempuan', '2002-11-02', 'Jl. Ahmad Yani No. 34, Banjarsari, Surakarta', '0009201789018', 'B', 'Amoksisilin', 4),
('USR-PAS-0071', 'pasien', 'RM-2026-0071', 'Laki-laki', '1971-09-12', 'Jl. Kapten Mulyadi No. 124, Serengan, Surakarta', '0005789617427', 'O', NULL, 2),
('USR-PAS-0072', 'pasien', 'RM-2026-0072', 'Perempuan', '1954-12-22', 'Jl. Slamet Riyadi No. 68, Banjarsari, Surakarta', '0007248258423', 'A', NULL, 2),
('USR-PAS-0073', 'pasien', 'RM-2026-0073', 'Laki-laki', '1955-06-04', 'Jl. Ki Hajar Dewantara No. 84, Pasar Kliwon, Surakarta', '0003781645815', 'A', 'Sulfonamida', 2),
('USR-PAS-0074', 'pasien', 'RM-2026-0074', 'Perempuan', '1955-07-04', 'Jl. Veteran Pasarkliwon No. 30, Banjarsari, Surakarta', '0003308745090', 'AB', 'Sulfonamida', 2),
('USR-PAS-0075', 'pasien', 'RM-2026-0075', 'Laki-laki', '1962-10-24', 'Jl. Veteran Pasarkliwon No. 105, Serengan, Surakarta', '0009730449971', 'B', NULL, 2),
('USR-PAS-0076', 'pasien', 'RM-2026-0076', 'Perempuan', '1968-06-04', 'Jl. Slamet Riyadi No. 102, Serengan, Surakarta', '0002952996248', 'A', NULL, 2),
('USR-PAS-0077', 'pasien', 'RM-2026-0077', 'Laki-laki', '1975-01-26', 'Jl. Ir. Sutami No. 18, Pasar Kliwon, Surakarta', '0003518496186', 'B', NULL, 2),
('USR-PAS-0078', 'pasien', 'RM-2026-0078', 'Perempuan', '1956-01-09', 'Jl. Veteran No. 29, Jebres, Surakarta', '0001566090561', 'B', NULL, 2),
('USR-PAS-0079', 'pasien', 'RM-2026-0079', 'Laki-laki', '1975-03-09', 'Jl. Ki Hajar Dewantara No. 30, Banjarsari, Surakarta', '0007340428136', 'B', 'Penisilin', 2),
('USR-PAS-0080', 'pasien', 'RM-2026-0080', 'Perempuan', '1972-08-17', 'Jl. Ki Hajar Dewantara No. 78, Colomadu, Karanganyar', '0001133790981', 'AB', 'Amoksisilin', 2),
('USR-PAS-0081', 'pasien', 'RM-2026-0081', 'Laki-laki', '1960-12-15', 'Jl. Veteran No. 17, Laweyan, Surakarta', '0006691628146', 'O', 'Aspirin', 2),
('USR-PAS-0082', 'pasien', 'RM-2026-0082', 'Perempuan', '1959-10-14', 'Jl. Ki Hajar Dewantara No. 56, Palur, Karanganyar', '0006276339732', 'B', 'Sulfonamida', 2),
('USR-PAS-0083', 'pasien', 'RM-2026-0083', 'Laki-laki', '1952-02-11', 'Jl. Ahmad Yani No. 40, Colomadu, Karanganyar', '0001288335378', 'B', NULL, 2),
('USR-PAS-0084', 'pasien', 'RM-2026-0084', 'Perempuan', '1972-12-24', 'Jl. Brigjen Slamet Riyadi No. 144, Kartasura, Sukoharjo', '0003877685081', 'AB', 'Penisilin', 2),
('USR-PAS-0085', 'pasien', 'RM-2026-0085', 'Laki-laki', '1952-01-10', 'Jl. Brigjen Slamet Riyadi No. 130, Pasar Kliwon, Surakarta', '0003070987704', 'B', NULL, 2),
('USR-PAS-0086', 'pasien', 'RM-2026-0086', 'Perempuan', '1964-02-25', 'Jl. Brigjen Slamet Riyadi No. 143, Jebres, Surakarta', '0008273403366', 'O', NULL, 2),
('USR-PAS-0087', 'pasien', 'RM-2026-0087', 'Laki-laki', '1965-06-01', 'Jl. Kolonel Sugiyono No. 18, Laweyan, Surakarta', '0005173893550', 'O', 'Aspirin', 2),
('USR-PAS-0088', 'pasien', 'RM-2026-0088', 'Perempuan', '1962-08-11', 'Jl. Brigjen Slamet Riyadi No. 22, Jebres, Surakarta', '0001668210614', 'B', 'Ibuprofen', 2),
('USR-PAS-0089', 'pasien', 'RM-2026-0089', 'Laki-laki', '1967-08-22', 'Jl. Kolonel Sugiyono No. 70, Pasar Kliwon, Surakarta', '0005783809766', 'AB', NULL, 2),
('USR-PAS-0090', 'pasien', 'RM-2026-0090', 'Perempuan', '1960-09-22', 'Jl. Brigjen Slamet Riyadi No. 15, Jebres, Surakarta', '0006172957943', 'A', NULL, 2),
('USR-PAS-0091', 'pasien', 'RM-2026-0091', 'Laki-laki', '1966-06-04', 'Jl. Veteran No. 34, Palur, Karanganyar', '0002521136431', 'AB', NULL, 2),
('USR-PAS-0092', 'pasien', 'RM-2026-0092', 'Perempuan', '1961-02-28', 'Jl. Kolonel Sugiyono No. 75, Banjarsari, Surakarta', '0002739600515', 'B', NULL, 2),
('USR-PAS-0093', 'pasien', 'RM-2026-0093', 'Laki-laki', '1961-12-12', 'Jl. Kolonel Sugiyono No. 103, Banjarsari, Surakarta', '0002458198451', 'B', NULL, 2),
('USR-PAS-0094', 'pasien', 'RM-2026-0094', 'Perempuan', '1955-02-17', 'Jl. Veteran No. 61, Banjarsari, Surakarta', '0005923940434', 'A', NULL, 2),
('USR-PAS-0095', 'pasien', 'RM-2026-0095', 'Laki-laki', '1951-11-03', 'Jl. Brigjen Slamet Riyadi No. 115, Kartasura, Sukoharjo', '0007988845536', 'A', 'Sulfonamida', 2),
('USR-PAS-0096', 'pasien', 'RM-2026-0096', 'Perempuan', '1961-11-10', 'Jl. Urip Sumoharjo No. 80, Colomadu, Karanganyar', '0002940955281', 'O', 'Penisilin', 2),
('USR-PAS-0097', 'pasien', 'RM-2026-0097', 'Laki-laki', '1973-11-28', 'Jl. Brigjen Slamet Riyadi No. 142, Jebres, Surakarta', '0003799620568', 'B', 'Ibuprofen', 2),
('USR-PAS-0098', 'pasien', 'RM-2026-0098', 'Perempuan', '1971-01-15', 'Jl. Ki Hajar Dewantara No. 45, Jebres, Surakarta', '0005976777081', 'B', NULL, 2),
('USR-PAS-0099', 'pasien', 'RM-2026-0099', 'Laki-laki', '1951-06-22', 'Jl. Ahmad Yani No. 17, Kartasura, Sukoharjo', '0009995834531', 'A', 'Amoksisilin', 2),
('USR-PAS-0100', 'pasien', 'RM-2026-0100', 'Perempuan', '1952-11-20', 'Jl. Veteran No. 90, Serengan, Surakarta', '0002683446724', 'O', NULL, 2),
('USR-PAS-0101', 'pasien', 'RM-2026-0101', 'Laki-laki', '2002-11-15', 'Jl. Lingkar Utara RT 08 RW 13 Palur Sukoharjo', NULL, NULL, NULL, NULL),
('USR-PAS-0102', 'pasien', 'RM-2026-0102', 'Perempuan', '2005-12-01', 'Jl. Kartika, rt.01/rw.04, Jebres,Surakarta', NULL, NULL, NULL, NULL),
('USR-PAS-0103', 'pasien', 'RM-2026-0103', 'Perempuan', '2006-07-23', 'Jl. Hamid Rusdi, Kota Malang', NULL, NULL, NULL, NULL),
('USR-PAS-0104', 'pasien', 'RM-2026-0104', 'Perempuan', '2006-07-23', 'Jl. Hamid Rusdi, Kota Malang', NULL, NULL, NULL, NULL),
('USR-PAS-0105', 'pasien', 'RM-2026-0105', 'Laki-laki', '2026-12-05', 'jl josjis', NULL, NULL, NULL, NULL),
('USR-PAS-0106', 'pasien', 'RM-2026-0106', 'Perempuan', '1978-08-06', 'Jl. Dr. Soetomo, Sine, Sragen\nJawa Tengah', NULL, NULL, NULL, NULL),
('USR-PAS-0107', 'pasien', 'RM-2026-0107', 'Perempuan', '2007-04-30', 'Sendowo, Yogyakarta', NULL, NULL, NULL, NULL),
('USR-PAS-0108', 'pasien', 'RM-2026-0108', 'Laki-laki', '2007-04-30', 'Sendowo, DIY', NULL, NULL, NULL, NULL),
('USR-PAS-0109', 'pasien', 'RM-2026-0109', 'Perempuan', '2026-12-05', 'Jl. Pramuka', NULL, NULL, NULL, NULL),
('USR-PAS-0110', 'pasien', 'RM-2026-0110', 'Laki-laki', '2003-11-11', 'Jl.kasian, Bantul', NULL, NULL, NULL, NULL),
('USR-PAS-0111', 'pasien', 'RM-2026-0111', 'Perempuan', '2007-01-07', 'Surakarta, Jawa Tengah', NULL, NULL, NULL, NULL),
('USR-PAS-0112', 'pasien', 'RM-2026-0112', 'Perempuan', '2004-03-02', 'Sleman', NULL, NULL, NULL, NULL),
('USR-PAS-0113', 'pasien', 'RM-2026-0113', 'Perempuan', '2026-12-05', 'Jl Anggrek', NULL, NULL, NULL, NULL),
('USR-PAS-0114', 'pasien', 'RM-2026-0114', 'Perempuan', '2007-02-01', 'Jalan Kolonel Sutarto Nomor 150K, Jebres', NULL, NULL, NULL, NULL),
('USR-PAS-0115', 'pasien', 'RM-2026-0115', 'Laki-laki', '2007-05-01', 'Kalitinggar, Padamara, Purbalingga', NULL, NULL, NULL, NULL),
('USR-PAS-0116', 'pasien', 'RM-2026-0116', 'Perempuan', '2006-01-11', 'Jl Tentara Pelajar', NULL, NULL, NULL, NULL),
('USR-PAS-0117', 'pasien', 'RM-2026-0117', 'Perempuan', '2006-12-25', 'sukoharjo', NULL, NULL, NULL, NULL),
('USR-PAS-0118', 'pasien', 'RM-2026-0118', 'Perempuan', '2007-07-29', 'Jl. Ir. Sutami No.36A, Jebres, Kec. Jebres, Kota Surakarta, Jawa Tengah 57126', NULL, NULL, NULL, NULL),
('USR-PAS-0119', 'pasien', 'RM-2026-0119', 'Perempuan', '2006-08-20', 'Perak Jombang Jawa Timur', NULL, NULL, NULL, NULL),
('USR-PAS-0120', 'pasien', 'RM-2026-0120', 'Perempuan', '2007-02-10', 'Jl. Gondang Timur 1 Bulusan  Tembalang', NULL, NULL, NULL, NULL),
('USR-PAS-0121', 'pasien', 'RM-2026-0121', 'Laki-laki', '2022-11-11', '-', NULL, NULL, NULL, 4),
('USR-PAS-0122', 'pasien', 'RM-2026-0122', 'Laki-laki', '2026-12-06', '-', NULL, NULL, NULL, 4),
('USR-PAS-0123', 'pasien', 'RM-2026-0123', 'Laki-laki', '2026-12-09', 'Surakarta', NULL, NULL, NULL, NULL),
('USR-PAS-0124', 'pasien', 'RM-2026-0124', 'Laki-laki', '2007-07-09', 'jsfafadfsdfafssd', NULL, NULL, NULL, NULL),
('USR-PAS-0125', 'pasien', 'RM-2026-0125', 'Perempuan', '2026-12-08', '-', NULL, NULL, NULL, 2),
('USR-PAS-0126', 'pasien', 'RM-2026-0126', 'Perempuan', '2007-02-23', 'Jl. Manggis, Surya Kencana, Menteng, Jakarta Pusat', NULL, NULL, NULL, NULL),
('USR-PAS-0127', 'pasien', 'RM-2026-0127', 'Perempuan', '2026-12-08', '-', NULL, NULL, NULL, 4),
('USR-PAS-0128', 'pasien', 'RM-2026-0128', 'Perempuan', '2006-01-10', 'Jl Ki Hajar Dewantara, Jebres, Surakarta, Jawa Tengah', NULL, NULL, NULL, NULL),
('USR-PAS-0129', 'pasien', 'RM-2026-0129', 'Perempuan', '2026-12-09', '-', NULL, NULL, NULL, 1),
('USR-PAS-0130', 'pasien', 'RM-2026-0130', 'Perempuan', '2004-02-25', 'Jalan Gadjah Mada Karangtengah Jakarta', NULL, NULL, NULL, NULL);

-- --------------------------------------------------------

--
-- Table structure for table `password_reset_tokens`
--

CREATE TABLE `password_reset_tokens` (
  `email` varchar(255) NOT NULL,
  `token` varchar(255) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `poli`
--

CREATE TABLE `poli` (
  `poli_id` tinyint(3) UNSIGNED NOT NULL AUTO_INCREMENT,
  `poli_nama` varchar(100) NOT NULL,
  `poli_keterangan` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`poli_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `poli`
--

INSERT INTO `poli` (`poli_id`, `poli_nama`, `poli_keterangan`) VALUES
(1, 'Poli Umum', NULL),
(2, 'Poli Umum & Geriatri (Lansia)', NULL),
(3, 'Poli KIA / Anak', NULL),
(4, 'Poli Gigi & Mulut', NULL),
(5, 'Poli Kandungan & Kebidanan', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `rekam_medis`
--

CREATE TABLE `rekam_medis` (
  `rekam_medis_id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT,
  `rekam_medis_antrean_id` bigint(20) UNSIGNED DEFAULT NULL,
  `rekam_medis_pasien_user_id` varchar(20) NOT NULL,
  `rekam_medis_dokter_user_id` varchar(20) NOT NULL,
  `rekam_medis_poli_id` tinyint(3) UNSIGNED NOT NULL,
  `rekam_medis_tanggal` date NOT NULL,
  `rekam_medis_keluhan` text NOT NULL,
  `rekam_medis_diagnosa` text NOT NULL,
  `rekam_medis_tanda_vital` text DEFAULT NULL,
  `rekam_medis_tindakan` text DEFAULT NULL,
  `rekam_medis_resep_obat` text DEFAULT NULL,
  `rekam_medis_catatan_dokter` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`rekam_medis_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `rekam_medis`
--

INSERT INTO `rekam_medis` (`rekam_medis_id`, `rekam_medis_antrean_id`, `rekam_medis_pasien_user_id`, `rekam_medis_dokter_user_id`, `rekam_medis_poli_id`, `rekam_medis_tanggal`, `rekam_medis_keluhan`, `rekam_medis_diagnosa`, `rekam_medis_tanda_vital`, `rekam_medis_tindakan`, `rekam_medis_resep_obat`, `rekam_medis_catatan_dokter`, `created_at`, `updated_at`) VALUES
(1, 24, 'USR-PAS-0111', 'USR-DOC-002', 4, '2026-12-06', 'eyJpdiI6IlpoaU5HRWY1ZUk5QXVUZEdqdGM4Q1E9PSIsInZhbHVlIjoiUU84Rk9tRGM2UWc1aGh6akhtN051QT09IiwibWFjIjoiMTRiOGUwOTM5NzY1MTY3YTc5OGM1NTI5ZGE4ODcxNTliYmZiMWI2NTdiYjViNGUxNDk3MWUwNzIwMGMwZGIwZSIsInRhZyI6IiJ9', 'eyJpdiI6Ik9zQkVyN1J2TlphNEFxMUZFWVBIdEE9PSIsInZhbHVlIjoiQnVyM3hINVlUYWlKWjRGdCs2a2k3QT09IiwibWFjIjoiNjcwZWMyYTc4ODNkZjZiYWZiYTQ4YzgyMDhkM2I3ODkxZWJhZjM3YzFkZDU1ZDA0OGU5YWIxNTIwMjA5ZGQyYiIsInRhZyI6IiJ9', 'eyJpdiI6IjBjcGMyY0FzZFRwd0NFUlFiN3k3ZWc9PSIsInZhbHVlIjoiSGoxSU0waTJyVHlGbUJPcGtJSWNaOW1PU0loeDZNeUIxcVArZWJlaWFua2wvWGhjQ1cyQlRLMWZtUmpLZzB3L3JTQm96Y0gvQlJsVWwrQ0UrQjBLT1E9PSIsIm1hYyI6ImM2MzEyNjM0OTliZTc3YWYwYmM0YzczZjM2ZGIyODUzYmE5MGJiMzY0YmQzNzZmNTc0NDhhNmM1Yjg2NTY5NDciLCJ0YWciOiIifQ==', 'eyJpdiI6IitHWFExVVJYeVVYZm9tNzZJNy85cUE9PSIsInZhbHVlIjoiRHJyTS9DRUF2S3lNeEdvaTN5cnpXdz09IiwibWFjIjoiNzM0ZDU4MzQ4ZTIwNmFmODdmOWY0ZDYyNTg5YjI1OGZhYzA4ZmU1MDk0MjgwMzI5NzE0MDYxM2UzM2RjODNmYyIsInRhZyI6IiJ9', 'eyJpdiI6ImJXL2dEZlN2ZHNlWHRkWktEZUo5WGc9PSIsInZhbHVlIjoiRE1BQWNMRlIrM2VOZ09nMXdldmdwTmlHcjk4K3ViV0E3TlhVMVhEeW0wZEhHSTF2U1V6ZkNkU0VQcWlqYWIxUiIsIm1hYyI6IjMyZDRiNDFmOGIzNjZkZDVhMWNiZjIxZjhiZGZiNjU3MmM2Y2M5YmZjNDgxOTNjZmRjNWYyNWZjMTlmOWI2NGMiLCJ0YWciOiIifQ==', 'eyJpdiI6IldFVGhpNjNuRkFpdWxhbmNvQ0pJcnc9PSIsInZhbHVlIjoiZElicHV6VFZyOHRDeFZ0ci93S1o5bVRlRFN3NHlKUkZlempHeTVJUHpqaz0iLCJtYWMiOiJjNzJmYjQ3ZGE0M2VlN2U2ZmU2MmY1MjcwN2RiZmMxYjQzYTNkYzk5NmJkNDM3YmVkYmQyNjljZWQwMGVlOTgyIiwidGFnIjoiIn0=', '2026-12-06 20:23:47', '2026-12-06 20:23:47'),
(2, 25, 'USR-PAS-0121', 'USR-DOC-002', 4, '2026-12-06', 'eyJpdiI6IkZDaTZLWjRSdGZ6Z05mWk5OMWpUaGc9PSIsInZhbHVlIjoicks4RTYwYldHTzh0OXhGYXhsZlpDZz09IiwibWFjIjoiYWZiYzlhM2E1MTlhMDE1NGRlMGFiMmJmYWM0ZTcyMjY0OTlmZWU2OGY0YThlZWFhYmIwMDIzMWVkMjI4MzkzNCIsInRhZyI6IiJ9', 'eyJpdiI6InZaTExVTnNUeEh4NTdNYkR6TmoxSkE9PSIsInZhbHVlIjoiU09tem0yWXRBamZuNkVmekR0NDZoQT09IiwibWFjIjoiNjVkMzBjNDY3NWZkMDcyYjNmMmYwN2M2OTYwOGIzOTBjOGJhZWIxODU2ZjVjNzdiYzMyZmM4MDc5YjgzYWQxYyIsInRhZyI6IiJ9', 'eyJpdiI6IjdxcVFscXlpYXFSMFZNU0h6U3FGZEE9PSIsInZhbHVlIjoiS2ZCWVFpOTJKV09kUitYeDhlL05QcGxtUGZTZ0IyS3VGM0laTkV2YmhHTk1OWGhhbnMwZmdOVUx1NkZLNzhEQnkyRlFGRDQvaFdBTXlXUkJuam5Yb2c9PSIsIm1hYyI6IjI5ZjhjODc3MWRjMTZmNGVjMmQ0ZGE0NzE4ODIzMjQ2MGU4NDVmOGU2YmFmMDI1Zjg2ZTUwYjczNGNhYjI0ZTciLCJ0YWciOiIifQ==', 'eyJpdiI6IlNQajZoVE55S1NpZHN1bDllOFRieEE9PSIsInZhbHVlIjoiUHR1UEQ4emdKeGpHQmRKUDdhdWJUUT09IiwibWFjIjoiOTA3NjUyMGRiMjA4NDExZjk2ZDM2MjE3NjhhMWE2Y2Q4OTY2NGM4MjBjNmVkMTljODZlNzlkZmY5MzdiZDE0ZSIsInRhZyI6IiJ9', 'eyJpdiI6IlVleU41OXBpSTZORlFPcnlObDZ2MFE9PSIsInZhbHVlIjoiRHQzRStQNS9WZHplQUNWdEh2bXp2UT09IiwibWFjIjoiZjU5ZDQ3NGM0MWRiNDAxYzA4YjQ3NTY4YTJmMWRjMjdjMDczNzFkMjQ2YjBiYWM0NTY3Mjc5YzBmNTA0M2Y5MCIsInRhZyI6IiJ9', NULL, '2026-12-06 20:28:41', '2026-12-06 20:28:41'),
(3, 26, 'USR-PAS-0122', 'USR-DOC-002', 4, '2026-12-06', 'eyJpdiI6Im1WOERndnVWZlc5Rjl6SUx3L3JPdnc9PSIsInZhbHVlIjoicDV5M0plTHFRd0ZpWWZOeE9CdS8vZz09IiwibWFjIjoiMTZiNTI2ZDc4OTQzOTY3NjEyM2JhYjhiYWRmMmEyMjBkMjgxOTY0Y2QwMzI2NTc4ODYzM2M4NjZiNjA4ZDI3NCIsInRhZyI6IiJ9', 'eyJpdiI6IlNiRkhUbm55WEliQ3hRYVR0QWlESWc9PSIsInZhbHVlIjoiSlpFS29QaFBkZHUwTVlhTmQ5a2IzZz09IiwibWFjIjoiZTEzYzYxMjc3MzM0NDc0OWQzYTQ4NmI4MTAyZGExNTIxY2Y2ZDJjZTgyOWY3MjhmMmY2NWYzY2U4YjQ5MGM4MyIsInRhZyI6IiJ9', 'eyJpdiI6Ijh4WDEyd0VUdTB3VFNJMXVYN1pRbUE9PSIsInZhbHVlIjoiQ0dVM0JnTUcxdXd2bjNKVC9ydGJNdldrcU1PbWhzbDJmcWR2UWthU1lFYnQwa3Fyb3JoL1VBVnBXSXlQTXlKMWdUeXMwS3BROFZYMzEvRURvTWVDOWc9PSIsIm1hYyI6IjkyMDkyZjExYjI1OTFiNmZiYzcyMzM5MjA1NGFmMDNiNzM0MTkwNjI2NWEzOWRjMjNiMjhhNzRhNWE1N2ViNzUiLCJ0YWciOiIifQ==', 'eyJpdiI6IlQzdnhweEJURHlrWWFqYUhkY0ZSTlE9PSIsInZhbHVlIjoiYzhsV25UUGhLQzU0NlFlU3R6NnNVZz09IiwibWFjIjoiNDlhMzE3NzhkMmFlZmJhYWI0NjAyYTgwOGE4ODAxYjViZDgzOTY4NDA3YzIyODI4ZjM4ODYzMDcyM2Y3ZDVlZiIsInRhZyI6IiJ9', 'eyJpdiI6IlUyOHNMSno3VWpDcHNXQzVJdlN6YUE9PSIsInZhbHVlIjoiWXJJYlB6OFk5S2dwQ1ROYkpIUkwxZz09IiwibWFjIjoiNTdhNDkyNDgyNzY3MmM5N2M4NGMyOGI0ZmNhOTZmZDcwMDEwMDc4ZWI0ZDA5MDBjMWFjZGU5NzE2NjJkNjMyNCIsInRhZyI6IiJ9', 'eyJpdiI6IlhzaEJyd1NveEFicW1QeElyYmxrN1E9PSIsInZhbHVlIjoiZ3l1NEtzOFhYYnRvZWZIajFWWk0rQT09IiwibWFjIjoiYjI0NGJlODgyNmIwYTQ1NDM1OWQ5NWY1ZjYzZWMyN2VkNDQ2Yzg3NDYwN2JjZTQ1ZmVjODFlZmM4NjBmYTY1OSIsInRhZyI6IiJ9', '2026-12-06 20:56:09', '2026-12-06 20:56:09'),
(4, 32, 'USR-PAS-0123', 'USR-DOC-002', 4, '2026-12-06', 'eyJpdiI6ImxNVFY1R21iQUFoZGxqbnl3RjEvdWc9PSIsInZhbHVlIjoiaUY0eC9JOXAxdys0UzA1UVFESzUrdz09IiwibWFjIjoiMGI3ZTBkNDUwM2VmNTQyYTJkYzcyZWZkNzUzMTc0NjVmOTM0MzNiNDFmYjNhYWUyODMyMDVkMmI2NWUwNDNhYyIsInRhZyI6IiJ9', 'eyJpdiI6IlYvZEZ5Vkg1dk94ZjZGekRNV2syMWc9PSIsInZhbHVlIjoiNjJtUzhjbDhQU0VqRDBhU0VSUVJSdz09IiwibWFjIjoiMDAyMjhmYjdlNzBlZmU0NWY3NmMwYzcwOWE3YTg5YjE4YzdiNDM1MzNkZGNmM2YwODA5OTYyNGI5MTM0ZDAwOSIsInRhZyI6IiJ9', 'eyJpdiI6InJQUUc1eDZvdkMycmtqNzBkQWpYdUE9PSIsInZhbHVlIjoid291cUFmRTgrY2JsL3A2VXlVbUpodHA5MmhpSmFCMUZvVU9YMXlzcTY0YkFkOG16QXU4UEtVUmoyeWNlTHA0bDYrNTFDVFpVTUpzZ1kwWllzOVJJZmc9PSIsIm1hYyI6IjU0Y2Y0OTRjNDMzMGNkN2JlYjIzZGU0ZTM1NmM2Y2FkZDA4MDRmZjAxZmY2MmJhN2JkM2E1NDgyY2EyMzVlMjgiLCJ0YWciOiIifQ==', 'eyJpdiI6ImpxWWZ6TWlqVlBrcWczbnQ0RXpyeFE9PSIsInZhbHVlIjoiQlUxbUxibG9rTHRMUmtSNGdhWEJ5Zz09IiwibWFjIjoiZTJmMmM4MTM5ZGU4OTQ2NDZhMjZjMGRjNWZlYTIzYThlYjJhMzUzNzc4YjM1ZTgzNTc2MTQyYjE4YTNmYWRmZSIsInRhZyI6IiJ9', 'eyJpdiI6ImhjQWFYR3hvbzh6WTBKV2U3VjlBcEE9PSIsInZhbHVlIjoieVJCRlgyN3BiRzF3aG1tOGlRMk84UT09IiwibWFjIjoiN2VmMGNlYjBiNmY1YzY1NzgyNTNmZjc2MWIyM2VhMTYyMDRiN2JhZmI2YjVkMDMxMzAyYzIyZjU2OGM4MzVkZCIsInRhZyI6IiJ9', 'eyJpdiI6IncrbSsxWFliOFNTaHJqV1AzK2FQbWc9PSIsInZhbHVlIjoiM2tHbnNZeTRKQUYzTjZ1a0RTbk8yUT09IiwibWFjIjoiNTYxNzk5MTkxOTQ3MzI0MzZlZjVhY2VhYWMyZjcyNmRkZTVkZGM3N2M0YzA1NmEzYTM1M2ViMjYzMjFjMjU3NiIsInRhZyI6IiJ9', '2026-12-06 22:59:33', '2026-12-06 22:59:33'),
(5, 16, 'USR-PAS-0119', 'USR-DOC-002', 4, '2026-12-08', 'eyJpdiI6IkU5TmRjemdwMHJ4ME9yMU5mNThjN2c9PSIsInZhbHVlIjoiV3NGWFlvWFJGUFk0K2JJalRxNGxmMHZSVVd4NmovQlMzM2RLZEozUTNIQkYza1JCM1FYcHlhTGxLM2s5Uk41bCIsIm1hYyI6IjM2MmZiMzI3ZWI4OTVhM2JlODg3YzRkMTZiOTBlNGU1OThkODMyOTgxOTA3NDQxNWRiNGIyODA5ZmUwMTkzMjAiLCJ0YWciOiIifQ==', 'eyJpdiI6Im1LQk9lMkFqcFBpTmg0ZjU2cnFUMmc9PSIsInZhbHVlIjoiS0hZdjZ5aThyQTRJVmFZRStCRFNQZ0I3NkJSZnRhOXVZTlJnY3l6N1h5RXRralFYNUVMaEhJZmJ4Sm1VYVJPaCIsIm1hYyI6ImIwOTUwMDY2NTZjZDdhNzYwZTcxNDAyNDc1NDhlYmFkOGVkMDgwYmUwYzRjMDFjN2Y0NDIwOWU4YmE4Yzc0ZDQiLCJ0YWciOiIifQ==', 'eyJpdiI6IlFxQ1NDNlZMMThGRWZxK3VHOUhYOUE9PSIsInZhbHVlIjoiTXJHZ1IvamFLRzdveDN5dUdFYlRRNGRnMEF2SE5ZOFNwaDVYdS9QQlJwR3FKYkZSbk02MW9xQ296TkFyT0NjNXhJTXAyV3Y3dTlqZTFZTll4Mm1LM1E9PSIsIm1hYyI6IjY1OTVmM2Y2MmJiOGE3YmI2ZWI1ZmMzZjViMGMxNWUzMWQzMzU1YWQzZmY0NTFkMTIwNzU4NWFjOTNkNGQzNjciLCJ0YWciOiIifQ==', 'eyJpdiI6IjRpVUtDcnNuMEU4M0ZkcG9UNmNISkE9PSIsInZhbHVlIjoiVk5CQ21zaFFVVjJ1VVhxNW44MTRmWjgwNWJVMGVqTitCOHZ0ZW4zeUJBUE53MFJjMEhRQUVDQjNKcTdwUGZrYk1FRGY1QnM4a2Z2bWNVR3V3QzFRUlE9PSIsIm1hYyI6IjgwMTVmYmIyZGNhMDE4ODc5ZmFmMDQzYWIwZmJjYTEzZjQ2ZDUzNTUxNjI3NGRhMTJjNDBkZGI0Njc4YTg1MTUiLCJ0YWciOiIifQ==', 'eyJpdiI6IjhjdXd4Yy9aTmxHN1JxQ1BYQkZTL0E9PSIsInZhbHVlIjoieitmMFlqZFZ2dEJxODFRSTJNSDdpMGpEMGh0ekJzaTJ3SkVDRngzbllDN0tGeExmcmV3THJWd1JiTFNGclo5cXZXNVBlSGIxRWpmQ3lGV0paTkJvVFE9PSIsIm1hYyI6IjIxYTg5OGM2MzVlZTZiNzE3OGFhMzc3OWQ5OGYwNmE0N2E1M2FmZGM2ODZmN2U5MmQzNmFhZGJiMzc5MGE4ZjgiLCJ0YWciOiIifQ==', 'eyJpdiI6IjcveGxnSXV4SklVQlJHT2ZvWWVNWlE9PSIsInZhbHVlIjoiQ043RWdMajNHT2k2WGp6REoreWVleW9YdHNuZjZTaTJHYUlXNkJ0UnFvaHNsdlphenlMMUhXNENFS0dGenVHWk1mcjFNWURiQ3NGM28xMmd6ZW1Lb1RMakhidEdEWjlLbXE4WGFoWjZkcVptS0E5VjF5RlcrbkRPcDNjYUJPYVpzQWczbzVSRlVuNGJpNUdQOWRNTUFlWGxFRlVCSGhJRWkwYlhZS1JpY0FiczFaaHh3cWs4aXZNTlRoWFRQOXMyRWN1cXhXOVB4K2tCTHQ4R0tzRlVBTjIzcHZpUm94cWl0TGdLWEtPSUFYcnZ2TXRNZkw5Y2k5QzdwQWNGOGRyR2MyOC9WcUtReUV4eFJXR2RpWE5qRlE9PSIsIm1hYyI6ImRkMTBkMmZhZWFlNDAyOWI4MmE5NjEwY2MzNjM4NmUwNDY3NmY4ZmIxYzJiNWMzNzdjZDhiNjQ0MzI3MzBkYjAiLCJ0YWciOiIifQ==', '2026-12-08 13:23:05', '2026-12-08 13:23:05'),
(6, 41, 'USR-PAS-0101', 'USR-DOC-004', 5, '2026-12-09', 'eyJpdiI6IlpBcU9SeU9qNmwrdVllQktSQ3J1N1E9PSIsInZhbHVlIjoiQ1hRa0JOQkVIay90aXZwUUplS2t0cXNkc1Faam5ML3BCRmlxZDU1MmcvMVp4Y2xVSzExTXFUVDlGbWozRG40NiIsIm1hYyI6IjUzYzlhZWI5MDM2N2QxZGE0OTBiYmFkMTI0Mzg4NzFlNDc3MzBiMTFkYWViNGNmNDMwYjc2N2JjNjA2NWQ4MTQiLCJ0YWciOiIifQ==', 'eyJpdiI6IlVsY0c1TmM2T2lhbzVvVmR5YjBTclE9PSIsInZhbHVlIjoiV1QxUi96ZlZMcVRlMjBjRmgwN2NkQnlDeEtKN2dHeVovalUzaUR1RmNoQ2NvYUd4WlRYdTcyb0p5RzVaVU9DWVVOS1kwdlA0aEZFaFozN3R2N3ZibkpSWjlENlIweEYxMEtLaENKVzNyMUE9IiwibWFjIjoiZWNiYjNlZjQyZDkwN2RlMTg1ZWVhYmE2MWNmOTBiMmNlY2E4YTBlY2ZjOTA4YmUxM2I2YWFhNmIzZWFiYmFmYiIsInRhZyI6IiJ9', 'eyJpdiI6IkdFMHE5Y0JlemVHYUorMHNSalBBZGc9PSIsInZhbHVlIjoibXVOVGFOV00yYVdXZXB6N3ZMaGRkZGc2SGM4QlNlTDl4WlBRRVRHSDRQbWpraCt3cDd5VWxPNHhWSjNYemUyRFlKM1Z4NndGR2FjRmNkNWJTK0p2Zmc9PSIsIm1hYyI6IjgxOTI1YzZkOTQ4MWQ4NGRjZGE3ODQ0MTM5NTM4NjJmYWQzMjgyZDJjMzA2NTFlNTk0ODljMmJhNmViYmE1NzUiLCJ0YWciOiIifQ==', 'eyJpdiI6IlU4Q1dncVV6MkhkMzlyS3VNd3V3V3c9PSIsInZhbHVlIjoiWEFNcm9jVVY4dmVoNDkzMDAvT0U0ZG1aQXRvOGkzak5xdGg3blZ5a2Nqd2VHMHZ6dWRsTkY0NDNmTGVRamloSUtUL0VqaERhSXVhUnhKcjRqd0tHUEdsTU5Yb0hId204c2lZdXhUMEFqTFJscTMvakZoNGZlVUdwdVFtR0F5R09ucmlZa0FiWVlsVVpubGVmL042Wm40aStIOWFPcjJvcXhCNVpFaElOdUdaNWtxY3o0R2UwOGdBaUcrcTEyc1ZvOXYxSjVuWjlQR0toanN1cVBGNWFrWFlOTnBlamtNaGgyVmhrQlFZK3BoTT0iLCJtYWMiOiIyZmNiMmE0ODRjZDVjYTk2NzUxMmM1MjA2NWMyZDVkMTk3MmE1MTAwYjlkN2Y5MDA2Y2FjMzg1NmI5YjJhNTc5IiwidGFnIjoiIn0=', 'eyJpdiI6IjRGcUNrdWVJaktoVndtR0lmcUNBZ2c9PSIsInZhbHVlIjoieCtvY2hKU21sclpod012R3hsZ21wWEJKM3c5SzR0VnV5L25XcXVXbEJNZENpYzFlUTA3aDJrSEhPTkM5WCtvcHRka3BmYTNPL2pQMVdLc1lYTTFGc1I0MkFlcGpoMFRLZXJWeU4vamp5cW1OT2YyeHNtNGFpbTVSQ2RHdGxheTlIclE3RVJ2dExSby9HZlNneXUvMERnPT0iLCJtYWMiOiJjNmI0MjA1ODU5NTJjYTNjNzNjZjBkZjgwMzU0ZDAxNTQ2ZmE2NzU5MTM5ZTZhMzMwMmY0MWI0NDdhOGVmY2VjIiwidGFnIjoiIn0=', 'eyJpdiI6Ik1UQVZXYS9DYktXeGFYeTlLV2lwVHc9PSIsInZhbHVlIjoiWDNHcFh1UjFMU2NDK1RrTXdaTlpUOFNsRDZWTDB3b1NLUEdaVHorV0k5Q3g2Q1NpSFhiWXVNNmM4bW1GTlpoTFdFc29BK3RRODV6WXhtSHBSR1FFdXQzRTBnSUxFdVRYMVZ1TmRlQjdPK0dFWWhGTTlkOUpGWU1EeEFGU1BEdzEiLCJtYWMiOiIxMDM5OGRlNjkxMDE2MjBjODFhZGZlYzEwODEyN2RhZGQ1OWRmZGJjYzM1YzUwNWY1NTRmYzM5MGQ5NGRiY2Y4IiwidGFnIjoiIn0=', '2026-12-09 09:33:05', '2026-12-09 09:33:05'),
(7, 53, 'USR-PAS-0101', 'USR-DOC-004', 5, '2026-12-09', 'eyJpdiI6Im44NVc5UGFhUlJXRjJ5dFRZYnFVZXc9PSIsInZhbHVlIjoiVWo4S09paXJ3TlhkczNtcmdvYWdacVR4RUJqKzdyZmtDMjluR1BKSGhzST0iLCJtYWMiOiI5MjJiYTE3NzcyYzdmMzJiMzgxOTViYzljMjhiMGY0NGU2ZDNiMjRhOTlhNzIxZjc4NDU0NGNmZDdhZWM1ZmI2IiwidGFnIjoiIn0=', 'eyJpdiI6InFKTmQ4RFR6ZGMzblkvTms1aFNBZFE9PSIsInZhbHVlIjoiQWl3dVcram9sUVhZWGFackpDSlIzdz09IiwibWFjIjoiNjc1ZTliZmVhZjA1NWE0Y2IzMTlkZmI4MDljZjkyZjMyNjYwNTViYzlhMDA2Y2QxZjcyMDc3MGVmMDA4ODFiZiIsInRhZyI6IiJ9', 'eyJpdiI6ImJJWHJuU2tNczl0aWJOby92dFAwOUE9PSIsInZhbHVlIjoiSjRkM2g1dkY1UTFZa2d2M0RWNnBGTE90RnpNWUNNZmI4WlA3SkhSSmRQYmlXWXg0OHJmSTRTbnh5dWtTYUdyalk0bVl3aU9oOUY0MmJYZ0ZTdE83emc9PSIsIm1hYyI6ImJhZjI0ZTVmMmU0N2M0MDg1NmNlZmI1OGM0MGM1OWI3MWUwNTQzYjZmOGMwZjlkYjFhMTA4YTRkNGFkMjliODAiLCJ0YWciOiIifQ==', 'eyJpdiI6IlZ5NlRtL0d4L0tROXBaVkszM3FCb2c9PSIsInZhbHVlIjoiZDg2NUo3Ump5dHVnNmpla2lBZVE3dz09IiwibWFjIjoiMDRkNTI2YzQzZTI5ZjgzZWEzNjllMGE3NzBhNGFkOTk0YmVmMTllZGNjMjc3ODlhZDg2NjRmNTYxY2JiMDI2YiIsInRhZyI6IiJ9', 'eyJpdiI6IlpLSVhlQUp2SHd1UWRyc1V2V0o5cGc9PSIsInZhbHVlIjoiNmxGTmtzcWVQd1lSTGs3Q0Vjb2Y2ek9DbGJ1WUdvY205ZjR6dEtRYm1xTT0iLCJtYWMiOiI5OWNiM2IyYmRjYTc4M2FiMDlmYWExZTg5NWVkM2FiZjU4NTU1MGYzYTI2NmQ2OWM3YzY4MGIzZjQ2M2ZkMTQ2IiwidGFnIjoiIn0=', 'eyJpdiI6ImxoZzJvWGFLTzdtYmxxZGFrWWVhSkE9PSIsInZhbHVlIjoiL1d2Z1FMNzQrRUFZL0V2aFFaazlMeXB2Qkd1T20xWkR4WW5kQU9wbGRmVT0iLCJtYWMiOiI5MmQ4YmVkNzkzZjdjMGY5NWQ3YTNlYmVjMTU3MWUyZDM5ODk1Mjc1Nzk4YmEwY2ZiNDhiOGE4Zjg1NWEwNTQ1IiwidGFnIjoiIn0=', '2026-12-09 11:15:01', '2026-12-09 11:15:01'),
(8, 60, 'USR-PAS-0130', 'USR-DOC-004', 5, '2026-12-09', 'eyJpdiI6Iko0U3V2akNGNkJHUnQxK2lvOE5YL3c9PSIsInZhbHVlIjoiRHlrVTFBSGE0WVZrQnF4RmVpZmNpYXV4Rm1DNW1GREgybVlRYlc3ZFdVZz0iLCJtYWMiOiIxZDlmOGMwN2QxMTMwNTRlYzYxZTc5M2JiODk2N2ZkNWNhNzliMzMwMGFjODFiYmNlZjg4MWE3YTNmMWM3YTI4IiwidGFnIjoiIn0=', 'eyJpdiI6Ii90N3VrUFRQQ1c5Um9mVlFTR01JNEE9PSIsInZhbHVlIjoibjhxb2pIMUYva1JGN1UxK1BWVVNVTVphVlJsR1FSU3dvREVSL1ZwZFRrYz0iLCJtYWMiOiIyMTM5YmMyZWRjYWQzNTQ3ODljYWUxZWY3YWQ4ZmMzNWZjNjc4YzJhZWY5YjY0Yjg4YjFmNzg4OTkzMzE3ODBiIiwidGFnIjoiIn0=', 'eyJpdiI6InM5VEFYTURGVkpuMVlEZlNmc2VSRUE9PSIsInZhbHVlIjoiakpyK0EwVXNrTWRuZFFXMHVFOFdLQ20vTlAwUVdmd09NQm1QYTFOc0JkV3ZvQWZUWS80ajU3NEFGMDVrZHJ2U21ET2tqZUpRQVRuUnRqNzFtWUxVbEE9PSIsIm1hYyI6Ijc0ODMxY2RkN2E5Y2VmY2QwNWUzZGZmZWY4Mzk2ZjM3YTNiODY4Mjg2YTIxNzc2OTU0OTI1NDVkMDc1NjBiYTQiLCJ0YWciOiIifQ==', 'eyJpdiI6InVab043MFBWbkxZNDNXM3FRM0ZBUGc9PSIsInZhbHVlIjoiV08rbWgxRnJVLzl3VFBhbzZyRFhOSDVuaHJET2thTHY5eGQ4cnVrNGdUalRQSm5nZ25QaTk5YXNkNnhTemdBeSIsIm1hYyI6ImNhNjNjYjFhYWNhNWVkZDQ5NDI1Yzg0MTAzMTVmODM0ODg3YTc2ZWMwM2JkYjBjZGZmMGNhMjAxY2ViZjUwYTAiLCJ0YWciOiIifQ==', 'eyJpdiI6Ild6alZMOWp4M0lzQjU3anRsQ0ZWZGc9PSIsInZhbHVlIjoiRDczenBpS2p6aCtyRXJsWFEyMkZlTU5hbFFMMWE3V0VORzVVY0tuWWdyZjRTMkVCUnBZVzZzc2NMOUJBMmJEMyIsIm1hYyI6IjkzNTQ1ZGVlYjM1OTlmMWY0ZGM0OTFhMTg2NTE3OWZjZmZjNzU3MWY1OGFhZDQ0YWU2MjAxZGFmNzVmYmExMTAiLCJ0YWciOiIifQ==', 'eyJpdiI6IjdmK2h4RGRxRDQ1S25OS05ETy93SEE9PSIsInZhbHVlIjoickczYVVzVTZWVVltVjAvVk9EZnFCUDVmajQ1djNMTGJRdzdEQlV0NVBkNlJ1UE14UEQyZVVyMW00ZGhtb3JtMk51T1BnUXdIMmtCb0NTQndmbSsxUGc9PSIsIm1hYyI6IjQwZWY4MjIxZTNlNGQ4ODBkZmU0ZTM0MjQ2NWU4ZWNhYzM2NDRmZjg2ZDJkNGNhNDc5NWRhM2U0NjA0YTNiMjEiLCJ0YWciOiIifQ==', '2026-12-09 11:23:28', '2026-12-09 11:23:28'),
(9, 61, 'USR-PAS-0130', 'USR-DOC-004', 5, '2026-12-09', 'eyJpdiI6Imd2S3NrZGFDZkp0OFQvM3NFL1hWZEE9PSIsInZhbHVlIjoiOUVGdDhVOCtTbjBqSDRLd090WHhoMjdkZDYyRWVhL2l6RmIwM0F3SEhteGhyS1k3azRnQ05JeitQS3lua3l5QyIsIm1hYyI6IjI4ZGFiYTI2ODE1ZjdiNWViZGQ4ZTEwOTE2NmIyNjM4ZGNiOWQ4ZDk4MDAxNjU0Y2VjODI1MzA0NzFlYzk2ZTYiLCJ0YWciOiIifQ==', 'eyJpdiI6IklpM0xJU0pERWVCUk9GV0pyMk42TEE9PSIsInZhbHVlIjoicEVUN0NXNnk3aFlWOFBaei9lY3ZEUT09IiwibWFjIjoiMzkwYTkwNDc2YzhjN2NmYWVmNDE2NDkzYzAwODJlZGE3ZDNhMTk4Y2FlM2UyNGQxNWQwOGQwOTk0Y2NhOGMyZiIsInRhZyI6IiJ9', 'eyJpdiI6IkhqR0lRbGc1WkZjeHVramdtdFRDOHc9PSIsInZhbHVlIjoiU2JZKzVGanZqUEt1bkRxRFVKL0laNXczWSt1RkZzcVNTWWRSUktsZTNvMEZ0U3JOUXAvN1VIUnk4OWVDZVl6MFJNUVdZTGs0SEFLRXpHVWpBSGFHbkE9PSIsIm1hYyI6ImVmZjQ2OTkxOTIyOGQ3ZjgzYzUwYjhjYmIxMWJjMDAwNzQ2YzBmZGY0NDFiYmI4NmRjMjk3ZWMzZjUzODIyMTMiLCJ0YWciOiIifQ==', 'eyJpdiI6Ii9WcmxicklnKzhEeEFzM1NNblk2L2c9PSIsInZhbHVlIjoiY2I3VkNQRGhPU3g5RlZnWjFqMnJFaGdwWk5TbUVKQVVRS2pRSFNTc2JvWT0iLCJtYWMiOiIzZDZmZWUxYmI2MzIyMTRmYTM5YWJjNTc3N2UwYTNlMTJhNjdlMWQ0MDM0MWMwNzJlMzRiOTZkMDA3MzYxOGE2IiwidGFnIjoiIn0=', 'eyJpdiI6InpGN3pXNDZ1eEl1RlVpOTltMW55Z2c9PSIsInZhbHVlIjoiK0lZSStpc01tTHJaZkZndGE3U3dhckpzdVdXOHpJNm93S0pMcm9kOVlFbz0iLCJtYWMiOiI3NWQwMjhhMmYzNjg4NTFlZDMxZmU5M2M3MTQ2ZjkxYWYzN2Q0NzdkYmMyMGQyM2U0ZWIxODY5OGNlMjdkYmIzIiwidGFnIjoiIn0=', 'eyJpdiI6IjA2b0hDM3NzdmsyQm9seTJEWjU0Snc9PSIsInZhbHVlIjoicDZDbWxGdER0OThmZCtLaHg5eHloQT09IiwibWFjIjoiOWUzYjkwZWUzMzgwODE0ZjJlYjNhZDA0MmQ2NTBjYjJiNDE2MTkzZGVmMmFjNjFjNGY4MjE3YWMzYzcyZmJlZCIsInRhZyI6IiJ9', '2026-12-09 13:19:31', '2026-12-09 13:19:31');

-- --------------------------------------------------------

--
-- Table structure for table `sessions`
--

CREATE TABLE `sessions` (
  `id` varchar(255) NOT NULL,
  `user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` text DEFAULT NULL,
  `payload` longtext NOT NULL,
  `last_activity` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `sessions`
--

INSERT INTO `sessions` (`id`, `user_id`, `ip_address`, `user_agent`, `payload`, `last_activity`) VALUES
('YXk354MHnn9Mlja1ASRpRobklJTIuRFYm91UO3LR', NULL, '114.10.151.115', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36', 'eyJfdG9rZW4iOiJybERpcjJUbnhUR21PTXlHV282Q3JaRVRueDg4NktnUnVXRTNPVkdEIiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cL2tsaW5pa3UuaW5maW5pdHlmcmVlYXBwLmNvbVwvaW5kZXgucGhwIiwicm91dGUiOm51bGx9LCJfZmxhc2giOnsib2xkIjpbXSwibmV3IjpbXX19', 1796748434);

-- --------------------------------------------------------

--
-- Table structure for table `staf`
--

CREATE TABLE `staf` (
  `staf_user_id` varchar(20) NOT NULL,
  `staf_role` enum('dokter','staf','pasien') NOT NULL DEFAULT 'staf',
  `staf_jabatan` varchar(100) NOT NULL,
  `staf_shiftnama` varchar(30) NOT NULL,
  `staf_shiftmulai` time NOT NULL,
  `staf_shiftselesai` time NOT NULL
) ;

--
-- Dumping data for table `staf`
--

INSERT INTO `staf` (`staf_user_id`, `staf_role`, `staf_jabatan`, `staf_shiftnama`, `staf_shiftmulai`, `staf_shiftselesai`) VALUES
('USR-ADM-001', 'staf', 'Admin Loket (Perekam Medis)', 'Pagi', '07:30:00', '14:30:00'),
('USR-ADM-002', 'staf', 'Admin Loket (IT & Operasional)', 'Siang', '13:30:00', '20:30:00');

-- --------------------------------------------------------

--
-- Table structure for table `user`
--

CREATE TABLE `user` (
  `user_id` varchar(20) NOT NULL,
  `user_role` enum('dokter','staf','pasien') NOT NULL,
  `user_nama` varchar(150) NOT NULL,
  `user_nik` char(16) NOT NULL,
  `user_nowa` varchar(15) NOT NULL,
  `user_email` varchar(100) DEFAULT NULL,
  `user_password` varchar(255) NOT NULL,
  `user_status` enum('aktif','nonaktif') NOT NULL DEFAULT 'aktif',
  `user_createdat` datetime NOT NULL DEFAULT current_timestamp(),
  `user_updatedat` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `user`
--

INSERT INTO `user` (`user_id`, `user_role`, `user_nama`, `user_nik`, `user_nowa`, `user_email`, `user_password`, `user_status`, `user_createdat`, `user_updatedat`) VALUES
('USR-ADM-001', 'staf', 'Rina Wijayanti, A.Md.RMIK', '3372045508950001', '081334567801', 'rinawijayanti771@gmail.com', '$2y$12$TltjvYor1e02S0eOh1A4xuuYaL9j6PX.wNU4TbjowN4AR0EFTDMd2', 'aktif', '2026-12-02 05:29:38', '2026-12-02 05:29:38'),
('USR-ADM-002', 'staf', 'Dedi Kurniawan, S.Kom', '3372051210920002', '081334567802', 'dedi.admin@kliniku.id', '$2y$12$TltjvYor1e02S0eOh1A4xuuYaL9j6PX.wNU4TbjowN4AR0EFTDMd2', 'aktif', '2026-12-02 05:29:38', '2026-12-02 05:29:38'),
('USR-DOC-001', 'dokter', 'dr. Andi Pratama, Sp.PD', '3372011205820001', '081225678901', 'dr.andi@kliniku.id', '$2y$12$3t6m4y2Nze/UyG6N76mEaOVnDgwbhi2gONyyi6O4Bu88BSXPJfoEK', 'aktif', '2026-12-02 05:29:37', '2026-12-02 05:29:37'),
('USR-DOC-002', 'dokter', 'drg. Siti Nurhaliza', '3372024809880002', '081225678902', 'sitinurhaliza4523@gmail.com', '$2y$12$3t6m4y2Nze/UyG6N76mEaOVnDgwbhi2gONyyi6O4Bu88BSXPJfoEK', 'aktif', '2026-12-02 05:29:37', '2026-12-02 05:29:37'),
('USR-DOC-003', 'dokter', 'dr. Budi Santoso, Sp.A', '3372031503790003', '081225678903', 'dr.budi@kliniku.id', '$2y$12$3t6m4y2Nze/UyG6N76mEaOVnDgwbhi2gONyyi6O4Bu88BSXPJfoEK', 'aktif', '2026-12-02 05:29:37', '2026-12-02 05:29:37'),
('USR-DOC-004', 'dokter', 'dr. Ratna Kartika, Sp.OG', '3372046207850004', '081225678904', 'ratnakartika134@gmail.com', '$2y$12$3t6m4y2Nze/UyG6N76mEaOVnDgwbhi2gONyyi6O4Bu88BSXPJfoEK', 'aktif', '2026-12-02 05:29:37', '2026-12-02 05:29:37'),
('USR-DOC-005', 'dokter', 'dr. Hendra Gunawan, Sp.PD', '3372051811860005', '081225678905', 'dr.hendra@kliniku.id', '$2y$12$3t6m4y2Nze/UyG6N76mEaOVnDgwbhi2gONyyi6O4Bu88BSXPJfoEK', 'aktif', '2026-12-02 05:29:37', '2026-12-02 05:29:37'),
('USR-PAS-0001', 'pasien', 'Yusuf Hidayat', '3372020912254658', '081323756669', 'lintarkertapati@student.uns.ac.id', '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0002', 'pasien', 'Hesti Pangestu', '3372025801169929', '085739587039', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0003', 'pasien', 'Gilang Susanto', '3372011302246882', '085291030736', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0004', 'pasien', 'Sari Wijaya', '3372036810154151', '089619335534', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0005', 'pasien', 'Hendra Hidayat', '3372031505193665', '085257683626', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0006', 'pasien', 'Maya Nugraha', '3372025812156314', '081240742311', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0007', 'pasien', 'Irfan Susanto', '3372041611228518', '081345551614', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0008', 'pasien', 'Endang Pangestu', '3372016502182797', '081394214382', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0009', 'pasien', 'Rian Nugraha', '3372012201179798', '085296028436', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0010', 'pasien', 'Ayu Nugraha', '3372015703175890', '089678137358', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0011', 'pasien', 'Prasetyo Pratama', '3372032706244924', '081242329237', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0012', 'pasien', 'Bella Gunawan', '3372046203233706', '085280823176', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0013', 'pasien', 'Muhammad Handayani', '3372011509185062', '081318593410', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0014', 'pasien', 'Zahra Saputra', '3372034202222161', '087841944441', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0015', 'pasien', 'Tri Firmansyah', '3372042608224120', '081223009833', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0016', 'pasien', 'Yuni Hidayat', '3372036407052791', '081335714784', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0017', 'pasien', 'Oki Utomo', '3372010409049857', '081222517517', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0018', 'pasien', 'Hanifah Saputra', '3372044107015346', '085748285503', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0019', 'pasien', 'Bambang Syahputra', '3372010206058812', '087881286543', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0020', 'pasien', 'Citra Utomo', '3372025902941652', '087821003626', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0021', 'pasien', 'Hadi Nugraha', '3372032111838492', '085219736572', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0022', 'pasien', 'Intan Santoso', '3372034802955670', '081368812137', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0023', 'pasien', 'Irfan Santoso', '3372052402923547', '085247816686', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0024', 'pasien', 'Citra Lestari', '3372034101983144', '089645159040', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0025', 'pasien', 'Irfan Santoso', '3372021810068042', '081315614174', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0026', 'pasien', 'Yuni Hidayat', '3372026007864879', '081333763566', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0027', 'pasien', 'Indra Wibowo', '3372042801024645', '081371780854', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0028', 'pasien', 'Maya Susanto', '3372055205917549', '089681969657', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0029', 'pasien', 'Bambang Hidayat', '3372032612818150', '087878642041', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0030', 'pasien', 'Anisa Pangestu', '3372034307966144', '089626726926', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0031', 'pasien', 'Aris Wijaya', '3372042207003852', '087886384014', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0032', 'pasien', 'Dian Syahputra', '3372025508889376', '085732775593', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0033', 'pasien', 'Eko Pratama', '3372012008068462', '085794525678', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0034', 'pasien', 'Wulandari Pratama', '3372054604028612', '081284813739', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0035', 'pasien', 'Danang Utomo', '3372022108915500', '085720399639', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0036', 'pasien', 'Endang Santoso', '3372024512942053', '085764707061', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0037', 'pasien', 'Muhammad Syahputra', '3372011607076764', '085262343121', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0038', 'pasien', 'Putri Pratama', '3372046211843705', '085727129912', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0039', 'pasien', 'Zainal Pratama', '3372040507033978', '081244917589', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0040', 'pasien', 'Intan Lestari', '3372054108921854', '085240094589', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0041', 'pasien', 'Wahyu Santoso', '3372012208934572', '085744392446', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0042', 'pasien', 'Indah Wijaya', '3372014712844979', '081250477742', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0043', 'pasien', 'Ahmad Lestari', '3372041207773507', '085733640702', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0044', 'pasien', 'Intan Susanto', '3372025505938614', '087891917334', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0045', 'pasien', 'Lukman Nugraha', '3372032310871167', '087835643159', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0046', 'pasien', 'Wulandari Firmansyah', '3372025002807626', '089642655866', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0047', 'pasien', 'Kurniawan Handayani', '3372020905792977', '089635848226', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0048', 'pasien', 'Intan Syahputra', '3372025004906913', '081350569669', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0049', 'pasien', 'Joko Santoso', '3372031901778691', '085769118721', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0050', 'pasien', 'Maya Firmansyah', '3372016211043486', '081385543051', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0051', 'pasien', 'Febri Kurnia', '3372041507945872', '087867556566', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0052', 'pasien', 'Wulandari Setiawan', '3372024602923848', '087820075036', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0053', 'pasien', 'Hadi Wijaya', '3372020308905335', '089689160218', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0054', 'pasien', 'Indah Nugraha', '3372034601995729', '085726690465', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0055', 'pasien', 'Prasetyo Sulistyo', '3372031401035103', '081222257687', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0056', 'pasien', 'Wulandari Sulistyo', '3372045410912495', '085756702542', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0057', 'pasien', 'Kurniawan Lestari', '3372051311771602', '085721819185', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0058', 'pasien', 'Eka Pratama', '3372054701796928', '087876906611', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0059', 'pasien', 'Dimas Pratama', '3372051003931225', '087864759583', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0060', 'pasien', 'Ratna Nugraha', '3372044808823370', '085735583290', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0061', 'pasien', 'Kurniawan Pangestu', '3372032405919023', '081369934576', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0062', 'pasien', 'Zahra Utomo', '3372034207848750', '089661167978', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0063', 'pasien', 'Tri Susanto', '3372041702021252', '089629348212', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0064', 'pasien', 'Zahra Rahayu', '3372056811037227', '085294127561', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0065', 'pasien', 'Hadi Kusuma', '3372012311818270', '081350193656', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0066', 'pasien', 'Lestari Lestari', '3372055409993951', '081333497411', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0067', 'pasien', 'Yusuf Nugraha', '3372040111795713', '089683363160', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0068', 'pasien', 'Wulandari Lestari', '3372044705928917', '081241837210', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0069', 'pasien', 'Ahmad Rahayu', '3372012810919139', '085240885967', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0070', 'pasien', 'Yuni Santoso', '3372034211028223', '081287789079', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0071', 'pasien', 'Fajar Setiawan', '3372051209719222', '085232084778', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0072', 'pasien', 'Bella Utomo', '3372046212546993', '081262958901', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0073', 'pasien', 'Tri Rahayu', '3372020406558725', '081293154172', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0074', 'pasien', 'Indah Wijaya', '3372024407551743', '081250851122', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0075', 'pasien', 'Lukman Gunawan', '3372022410627798', '089623290458', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0076', 'pasien', 'Octavia Sulistyo', '3372034406689921', '089658140388', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0077', 'pasien', 'Yusuf Kurnia', '3372032601754991', '081385776373', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0078', 'pasien', 'Kartika Santoso', '3372024901563130', '087843642236', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0079', 'pasien', 'Tri Susanto', '3372010903753077', '089666500369', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0080', 'pasien', 'Ratna Syahputra', '3372025708721711', '089698436473', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0081', 'pasien', 'Nugroho Hidayat', '3372011512602324', '085291644298', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0082', 'pasien', 'Juwita Sulistyo', '3372015410592875', '089697364555', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0083', 'pasien', 'Muhammad Lestari', '3372041102526121', '089644210729', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0084', 'pasien', 'Citra Lestari', '3372036412723132', '087818050510', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0085', 'pasien', 'Hendra Lestari', '3372051001526120', '085223905032', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0086', 'pasien', 'Lestari Gunawan', '3372036502644706', '085785291541', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0087', 'pasien', 'Indra Wijaya', '3372020106653348', '087898227303', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0088', 'pasien', 'Gita Rahayu', '3372025108627063', '085253537934', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39');
INSERT INTO `user` (`user_id`, `user_role`, `user_nama`, `user_nik`, `user_nowa`, `user_email`, `user_password`, `user_status`, `user_createdat`, `user_updatedat`) VALUES
('USR-PAS-0089', 'pasien', 'Bambang Kusuma', '3372042208678958', '087869330166', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0090', 'pasien', 'Juwita Syahputra', '3372036209601745', '081363051354', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0091', 'pasien', 'Danang Nugraha', '3372010406669150', '089667801537', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0092', 'pasien', 'Nurul Pratama', '3372036802618034', '087864280720', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0093', 'pasien', 'Febri Kurnia', '3372011212618156', '081242657384', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0094', 'pasien', 'Citra Pangestu', '3372055702554177', '085257123808', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0095', 'pasien', 'Wahyu Santoso', '3372020311519096', '085785663295', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0096', 'pasien', 'Citra Firmansyah', '3372035011611921', '085278093604', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0097', 'pasien', 'Guntur Wijaya', '3372012811739308', '085772104107', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0098', 'pasien', 'Putri Pangestu', '3372015501716627', '089621318464', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0099', 'pasien', 'Muhammad Lestari', '3372052206511858', '089696879854', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0100', 'pasien', 'Juwita Nugraha', '3372026011526462', '081288213973', NULL, '$2y$12$REUThG.89Gz3x2WUbAwSquT0ZsTS8Tj7gEAeoqNPqJA6rHw7zS3mS', 'aktif', '2026-12-02 05:29:39', '2026-12-02 05:29:39'),
('USR-PAS-0101', 'pasien', 'Jake Sim', '3179093398983928', '083837323370', 'jakesim0067@gmail.com', '$2y$12$.AAdC7S6vuew3riJUZFF3ulU8IAOxgOUl4Bab7APBTQPIQew4iw7i', 'aktif', '2026-12-02 08:17:52', '2026-12-02 08:17:52'),
('USR-PAS-0102', 'pasien', 'Rara Rungseng', '3312145601050003', '085951564958', 'rararungseng@gmail.com', '$2y$12$MlMWmiAaE1lbcqbDVOuFv.j8NDluQJS2N6QWiwShfNm0uRsjzQ37C', 'aktif', '2026-12-02 12:31:02', '2026-12-02 12:34:05'),
('USR-PAS-0103', 'pasien', 'Brillian Alif Wibowo', '3314758213946184', '0895363475632', 'namasayamasian1234@gmail.com', '$2y$12$pN7B1uu1Y9GZemomGRFTzumj8Vegxi3cQddmm.Ymu/gwD4YxkpvCO', 'aktif', '2026-12-05 10:24:29', '2026-12-05 10:24:29'),
('USR-PAS-0104', 'pasien', 'ian wibowo', '3314567892350761', '0895363475932', 'brillianalif1234@gmail.com', '$2y$12$WTSbBJJg4rQjmA8S0oaZkOaYtHLWCSxQYeU5anKq1IeU6P.mdZo32', 'aktif', '2026-12-05 10:31:54', '2026-12-05 10:31:54'),
('USR-PAS-0105', 'pasien', 'Nabila Amalia', '0558582161326425', '085815273631', 'hayiseaila@gmail.com', '$2y$12$1HnfIqoTYyh19RLgN1bx0OCtEL8.7maJQHNhuZegXks03WASQAUxK', 'aktif', '2026-12-05 10:42:27', '2026-12-05 10:42:27'),
('USR-PAS-0106', 'pasien', 'Paryanti', '3336668889638812', '089667765656', 'purwaantii78@gmail.com', '$2y$12$mCMAAttbxpWuDMhbTtvLt.V45hXMi6ZXVCUwgCtVmQ5.TSY/nUcaW', 'aktif', '2026-12-05 10:57:19', '2026-12-05 10:57:19'),
('USR-PAS-0107', 'pasien', 'Irma Surya Ningrum', '2563185236975236', '083800385236', 'irmasurya138@gmail.com', '$2y$12$7LnJAPwNGwMN7nZ5ZqljvuSCJOCvQWIErDomVjxxLsZndDi2HRWuu', 'aktif', '2026-12-05 11:08:56', '2026-12-05 11:08:56'),
('USR-PAS-0108', 'pasien', 'Irma Surya Ningrum', '2536253625362536', '083800385236', 'irmasurya782@gmail.com', '$2y$12$SZYEQbLyVG9KjCXfT6BcmexWYE72c/9Jcem3RRZQ2Ge4PPv3Sqyb2', 'aktif', '2026-12-05 11:10:10', '2026-12-05 11:10:10'),
('USR-PAS-0109', 'pasien', 'Michi', '1234567891011121', '081234567890', 'michi@gmail.com', '$2y$12$AkIluCB2Vsf9eUjl6EIdKuQfF1RuL0hmqqTaCvrkpldLtfUbFsR7y', 'aktif', '2026-12-05 12:16:31', '2026-12-05 12:16:31'),
('USR-PAS-0110', 'pasien', 'Popoy', '1111111111111111', '082223449101', 'intandefita.2025@student.uny.ac.id', '$2y$12$.xwYNgcJfzVnZ.qCRwhjU.yNiPPsB0b9LIY8NcxYzz9chBHec8xse', 'aktif', '2026-12-05 12:41:25', '2026-12-05 12:41:25'),
('USR-PAS-0111', 'pasien', 'John Doe', '1234567890123456', '08989898989', 'hapussekarang@gmail.com', '$2y$12$KBDuEhTwCaiqTMbVSMrOkuagvVUkyF.OJ8k6IFG/LWOfN80a3HD96', 'aktif', '2026-12-05 14:55:26', '2026-12-05 14:55:26'),
('USR-PAS-0112', 'pasien', 'dimas', '1234567891011123', '081232567656', 'cendetmania1999@gmail.com', '$2y$12$FF65UsYSXnGKuugodAaWcuJK0hCkZW36xkxg.WeTKk6FAJo3nZt5q', 'aktif', '2026-12-05 15:08:30', '2026-12-05 15:08:30'),
('USR-PAS-0113', 'pasien', 'michie', '1122334455667788', '081234567890', 'cillacenilla@gmail.com', '$2y$12$VXZ7vkBSgSbNXLWlqn5CTOHzOcvpZe9LQ3wAUaB5R.gYe3Qe8A2ny', 'aktif', '2026-12-05 15:08:31', '2026-12-05 15:08:31'),
('USR-PAS-0114', 'pasien', 'Nisa Ayu Khoiri Azizah', '1234567890123457', '085726538892', 'nisaayu7@student.uns.ac.id', '$2y$12$KIfqoxaq65zhn/S6bG3UlOsnVhWwVSmOhNBDzzOlWa1w3uKBJ4zhG', 'aktif', '2026-12-05 16:49:59', '2026-12-05 16:49:59'),
('USR-PAS-0115', 'pasien', 'Kaishan Arya Setiko', '0000000000000000', '085747272727', 'karyasetiko@student.uns.ac.id', '$2y$12$vB.O4.LqqAZNuZZZqb4Gd.Q4QtBuv3pSKGtKS5WI0Gc1TBd/XcEnS', 'aktif', '2026-12-05 17:07:14', '2026-12-05 17:07:14'),
('USR-PAS-0116', 'pasien', 'Ramadana Brilliant Jaya', '1234567812345678', '081234567890', 'brilliantjaya7@gmail.com', '$2y$12$YN7SQvZuB7508XMkqSKqYOU6EsvVtYpfFO6NEGbEAEGFEP/zNW0MS', 'aktif', '2026-12-05 17:38:24', '2026-12-05 17:38:24'),
('USR-PAS-0117', 'pasien', 'Risti Maya Fajri', '3311076812060002', '089512419405', 'ristimayafajri@student.uns.ac.id', '$2y$12$BM/YGsz.qKa6iLLztbb1ZOn.o07OlliOv3dlUP9sq1WwTUqYCE/Pi', 'aktif', '2026-12-06 01:11:07', '2026-12-06 01:11:07'),
('USR-PAS-0118', 'pasien', 'Dzaki Al', '3179999999999999', '081325808133', 'dzaki.al.t@gmail.com', '$2y$12$GX1M1t9PkDLre06eLVpCu.6GOdkY7Q.0NccEjaO0TJ6A9WU/m0Ooq', 'aktif', '2026-12-06 03:20:29', '2026-12-06 03:20:29'),
('USR-PAS-0119', 'pasien', 'Stephen Murdock', '1234567812345679', '081122334567', 'stephensonzzzzz@gmail.com', '$2y$12$6CSDqngQZqLAxGyct2p0J.COEpCQ8X70D7v7ZseOSGItHCpNgAjtO', 'aktif', '2026-12-06 03:27:39', '2026-12-06 03:27:39'),
('USR-PAS-0120', 'pasien', 'Airiellq Luthfi', '1234567891234567', '085602655122', 'luthfiairiella@gmail.com', '$2y$12$u8nlT1J5q5eLIbNtAbgL7.zyx0621OrEcWnnWu6gcxmIM7M39XAGG', 'aktif', '2026-12-06 03:31:05', '2026-12-06 03:31:05'),
('USR-PAS-0121', 'pasien', 'Rio', '1111111111222222', '0909989898', NULL, '$2y$12$cRhKPykrQZkun5i23eu2hO5W2CNmnv.2p6l5aEdCqJm3s8eKfgdC6', 'aktif', '2026-12-06 12:28:15', '2026-12-06 12:28:15'),
('USR-PAS-0122', 'pasien', 'Siti', '2222222222555555', '0898989898', NULL, '$2y$12$bqRqh/gjuyBI3BTGB6vcUOE4JvXKx/y4/O43picA2fzFYog0HIuiW', 'aktif', '2026-12-06 12:38:26', '2026-12-06 12:38:26'),
('USR-PAS-0123', 'pasien', 'Soekarto', '1231231231231231', '089898765565', 'muhammadfaizniwansyah23@gmail.com', '$2y$12$.2ci3jtoWH/ydpXMT.3XiuVEPhFHWTswHQOMQJGF8jQO4poPSUJcC', 'aktif', '2026-12-06 14:02:59', '2026-12-08 06:34:00'),
('USR-PAS-0124', 'pasien', 'Nufail', '3333333333333333', '0829127398174', 'nufail1123@student.uns.ac.id', '$2y$12$Lu5MU9wS74SeIT2g5amaWeottQ2.U3irHK.bM3yneAze1MN8wGFAW', 'aktif', '2026-12-07 05:47:33', '2026-12-08 17:10:48'),
('USR-PAS-0125', 'pasien', 'Bambang suharyono', '2351698252123567', '08765432017', NULL, '$2y$12$OvtlOiZioOoot/GMRo51MOXHcUT4LhX1J82aZ5o4Wqb161lelHErK', 'aktif', '2026-12-08 16:42:20', '2026-12-08 16:42:20'),
('USR-PAS-0126', 'pasien', 'Nabela Azzahra', '3312345678901234', '082136964077', 'nunablade@gmail.com', '$2y$12$bOLDoDeL9B2UUK46Zy6UhOhaRXTZsWjBT69aHuQml3VHf5MZxKzNO', 'aktif', '2026-12-08 16:57:06', '2026-12-08 16:57:06'),
('USR-PAS-0127', 'pasien', 'Mirda Kinasih', '3212345678901234', '0812345678901', NULL, '$2y$12$rnswmLcq609/AB8kBA.HDem1piXyvIFkMLfO/pB8.Ib9jV8MkIrwm', 'aktif', '2026-12-08 17:04:50', '2026-12-08 17:04:50'),
('USR-PAS-0128', 'pasien', 'Denanta Putra Swaja', '3171119870567734', '089657864435', 'mirdakinasih@student.uns.ac.id', '$2y$12$6g6Qj2MppsQcx3SHwUCWOu3QqDO.8Ui.gHEB0HmiZTsaGDjvCyCpW', 'aktif', '2026-12-08 23:14:04', '2026-12-08 23:14:04'),
('USR-PAS-0129', 'pasien', 'joko sutrisno', '3425689720108790', '0856728921', NULL, '$2y$12$0eDYCGAH4xsZ.q2rHdRFQu3BmuH98zGyPpa.dyYbcVI5h9c3n7ff6', 'aktif', '2026-12-09 02:03:08', '2026-12-09 02:03:08'),
('USR-PAS-0130', 'pasien', 'Mahera Azdana Putra', '3321445561237896', '089765432123', 'tsragen58@gmail.com', '$2y$12$LfD2Z.WpqfyZSpXxTClcPek3izPiD3qDr8ZaOD1.tTJDu.xtmlsb2', 'aktif', '2026-12-09 03:03:32', '2026-12-09 03:03:32');

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `email_verified_at` timestamp NULL DEFAULT NULL,
  `password` varchar(255) NOT NULL,
  `remember_token` varchar(100) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `antrean`
--
ALTER TABLE `antrean`
  ADD UNIQUE KEY `uq_antrean_poli_tgl_angka` (`antrean_poli_id`,`antrean_tanggal`,`antrean_angka`),
  ADD UNIQUE KEY `uq_antrean_qr_code` (`antrean_qr_code`),
  ADD KEY `fk_antrean_jadwal` (`antrean_jadwal_id`),
  ADD KEY `idx_antrean_poli_tgl_status` (`antrean_poli_id`,`antrean_tanggal`,`antrean_status`),
  ADD KEY `idx_antrean_dokter_tgl` (`antrean_dokter_user_id`,`antrean_tanggal`),
  ADD KEY `idx_antrean_pasien_tgl` (`antrean_pasien_user_id`,`antrean_tanggal`);

--
-- Indexes for table `cache`
--
ALTER TABLE `cache`
  ADD PRIMARY KEY (`key`),
  ADD KEY `cache_expiration_index` (`expiration`);

--
-- Indexes for table `cache_locks`
--
ALTER TABLE `cache_locks`
  ADD PRIMARY KEY (`key`),
  ADD KEY `cache_locks_expiration_index` (`expiration`);

--
-- Indexes for table `dokter`
--
ALTER TABLE `dokter`
  ADD PRIMARY KEY (`dokter_user_id`),
  ADD UNIQUE KEY `uq_dokter_sip` (`dokter_sip`),
  ADD UNIQUE KEY `uq_dokter_nip` (`dokter_nip`),
  ADD KEY `idx_dokter_poli` (`dokter_poli_id`),
  ADD KEY `fk_dokter_user` (`dokter_user_id`,`dokter_role`);

--
-- Indexes for table `failed_jobs`
--
ALTER TABLE `failed_jobs`
  ADD UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`),
  ADD KEY `failed_jobs_connection_queue_failed_at_index` (`connection`,`queue`,`failed_at`);

--
-- Indexes for table `jadwal`
--
ALTER TABLE `jadwal`
  ADD UNIQUE KEY `uq_jadwal_dokterharijam` (`jadwal_dokter_user_id`,`jadwal_hari`,`jadwal_jammulai`);

--
-- Indexes for table `jobs`
--
ALTER TABLE `jobs`
  ADD KEY `jobs_queue_index` (`queue`);

--
-- Indexes for table `job_batches`
--
ALTER TABLE `job_batches`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `migrations`
--

--
-- Indexes for table `pasien`
--
ALTER TABLE `pasien`
  ADD PRIMARY KEY (`pasien_user_id`),
  ADD UNIQUE KEY `uq_pasien_norm` (`pasien_norm`),
  ADD UNIQUE KEY `uq_pasien_nobpjs` (`pasien_nobpjs`),
  ADD KEY `idx_pasien_poli` (`pasien_poli_id`),
  ADD KEY `fk_pasien_user` (`pasien_user_id`,`pasien_role`);

--
-- Indexes for table `password_reset_tokens`
--
ALTER TABLE `password_reset_tokens`
  ADD PRIMARY KEY (`email`);

--
-- Indexes for table `poli`
--
ALTER TABLE `poli`
  ADD UNIQUE KEY `uq_poli_nama` (`poli_nama`);

--
-- Indexes for table `rekam_medis`
--
ALTER TABLE `rekam_medis`
  ADD UNIQUE KEY `uq_rm_antrean` (`rekam_medis_antrean_id`),
  ADD KEY `fk_rm_poli` (`rekam_medis_poli_id`),
  ADD KEY `idx_rm_pasien_tgl` (`rekam_medis_pasien_user_id`,`rekam_medis_tanggal`),
  ADD KEY `idx_rm_dokter_tgl` (`rekam_medis_dokter_user_id`,`rekam_medis_tanggal`);

--
-- Indexes for table `sessions`
--
ALTER TABLE `sessions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `sessions_user_id_index` (`user_id`),
  ADD KEY `sessions_last_activity_index` (`last_activity`);

--
-- Indexes for table `staf`
--
ALTER TABLE `staf`
  ADD PRIMARY KEY (`staf_user_id`),
  ADD KEY `fk_staf_user` (`staf_user_id`,`staf_role`);

--
-- Indexes for table `user`
--
ALTER TABLE `user`
  ADD PRIMARY KEY (`user_id`),
  ADD UNIQUE KEY `uq_user_idrole` (`user_id`,`user_role`),
  ADD UNIQUE KEY `uq_user_nik` (`user_nik`),
  ADD UNIQUE KEY `uq_user_email` (`user_email`),
  ADD KEY `idx_user_role` (`user_role`),
  ADD KEY `idx_user_nama` (`user_nama`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD UNIQUE KEY `users_email_unique` (`email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `antrean`
--

--
-- AUTO_INCREMENT for table `failed_jobs`
--

--
-- AUTO_INCREMENT for table `jadwal`
--

--
-- AUTO_INCREMENT for table `jobs`
--

--
-- AUTO_INCREMENT for table `migrations`
--

--
-- AUTO_INCREMENT for table `poli`
--

--
-- AUTO_INCREMENT for table `rekam_medis`
--

--
-- AUTO_INCREMENT for table `users`
--

--
-- Constraints for dumped tables
--

--
-- Constraints for table `antrean`
--
-- [TiDB] Foreign key tidak ditegakkan oleh TiDB; blok berikut dinonaktifkan.
-- ALTER TABLE `antrean`
--   ADD CONSTRAINT `fk_antrean_dokter` FOREIGN KEY (`antrean_dokter_user_id`) REFERENCES `dokter` (`dokter_user_id`) ON DELETE CASCADE,
--   ADD CONSTRAINT `fk_antrean_jadwal` FOREIGN KEY (`antrean_jadwal_id`) REFERENCES `jadwal` (`jadwal_id`) ON DELETE SET NULL,
--   ADD CONSTRAINT `fk_antrean_pasien` FOREIGN KEY (`antrean_pasien_user_id`) REFERENCES `pasien` (`pasien_user_id`) ON DELETE CASCADE,
--   ADD CONSTRAINT `fk_antrean_poli` FOREIGN KEY (`antrean_poli_id`) REFERENCES `poli` (`poli_id`) ON DELETE CASCADE;

--
-- Constraints for table `dokter`
--
-- [TiDB] Foreign key tidak ditegakkan oleh TiDB; blok berikut dinonaktifkan.
-- ALTER TABLE `dokter`
--   ADD CONSTRAINT `fk_dokter_poli` FOREIGN KEY (`dokter_poli_id`) REFERENCES `poli` (`poli_id`) ON UPDATE CASCADE,
--   ADD CONSTRAINT `fk_dokter_user` FOREIGN KEY (`dokter_user_id`,`dokter_role`) REFERENCES `user` (`user_id`, `user_role`) ON DELETE CASCADE;

--
-- Constraints for table `jadwal`
--
-- [TiDB] Foreign key tidak ditegakkan oleh TiDB; blok berikut dinonaktifkan.
-- ALTER TABLE `jadwal`
--   ADD CONSTRAINT `fk_jadwal_dokter` FOREIGN KEY (`jadwal_dokter_user_id`) REFERENCES `dokter` (`dokter_user_id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Constraints for table `pasien`
--
-- [TiDB] Foreign key tidak ditegakkan oleh TiDB; blok berikut dinonaktifkan.
-- ALTER TABLE `pasien`
--   ADD CONSTRAINT `fk_pasien_poli` FOREIGN KEY (`pasien_poli_id`) REFERENCES `poli` (`poli_id`) ON DELETE SET NULL ON UPDATE CASCADE,
--   ADD CONSTRAINT `fk_pasien_user` FOREIGN KEY (`pasien_user_id`,`pasien_role`) REFERENCES `user` (`user_id`, `user_role`) ON DELETE CASCADE;

--
-- Constraints for table `rekam_medis`
--
-- [TiDB] Foreign key tidak ditegakkan oleh TiDB; blok berikut dinonaktifkan.
-- ALTER TABLE `rekam_medis`
--   ADD CONSTRAINT `fk_rm_antrean` FOREIGN KEY (`rekam_medis_antrean_id`) REFERENCES `antrean` (`antrean_id`) ON DELETE SET NULL,
--   ADD CONSTRAINT `fk_rm_dokter` FOREIGN KEY (`rekam_medis_dokter_user_id`) REFERENCES `dokter` (`dokter_user_id`) ON DELETE CASCADE,
--   ADD CONSTRAINT `fk_rm_pasien` FOREIGN KEY (`rekam_medis_pasien_user_id`) REFERENCES `pasien` (`pasien_user_id`) ON DELETE CASCADE,
--   ADD CONSTRAINT `fk_rm_poli` FOREIGN KEY (`rekam_medis_poli_id`) REFERENCES `poli` (`poli_id`) ON DELETE CASCADE;

--
-- Constraints for table `staf`
--
-- [TiDB] Foreign key tidak ditegakkan oleh TiDB; blok berikut dinonaktifkan.
-- ALTER TABLE `staf`
--   ADD CONSTRAINT `fk_staf_user` FOREIGN KEY (`staf_user_id`,`staf_role`) REFERENCES `user` (`user_id`, `user_role`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;


-- [TiDB] Set counter AUTO_INCREMENT setelah import data eksplisit
ALTER TABLE `antrean` AUTO_INCREMENT = 65;
ALTER TABLE `failed_jobs` AUTO_INCREMENT = 1;
ALTER TABLE `jadwal` AUTO_INCREMENT = 25;
ALTER TABLE `jobs` AUTO_INCREMENT = 1;
ALTER TABLE `migrations` AUTO_INCREMENT = 14;
ALTER TABLE `poli` AUTO_INCREMENT = 6;
ALTER TABLE `rekam_medis` AUTO_INCREMENT = 10;
ALTER TABLE `users` AUTO_INCREMENT = 1;