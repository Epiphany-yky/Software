-- ============================================
-- 记账应用 - 数据库建表SQL
-- 在宝塔面板 > 数据库 > phpMyAdmin 中执行
-- ============================================

-- 用户表（如已存在则跳过）
CREATE TABLE IF NOT EXISTS `users` (
    `user_id` INT AUTO_INCREMENT PRIMARY KEY,
    `username` VARCHAR(50) NOT NULL UNIQUE,
    `password` VARCHAR(255) NOT NULL,
    `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 交易记录表
CREATE TABLE IF NOT EXISTS `transactions` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `user_id` INT NOT NULL,
    `amount` DECIMAL(12,2) NOT NULL,
    `category_id` INT NOT NULL,
    `type` TINYINT NOT NULL COMMENT '0=收入, 1=支出',
    `date` DATE NOT NULL,
    `note` VARCHAR(200) DEFAULT '',
    `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
    INDEX `idx_user_date` (`user_id`, `date`),
    INDEX `idx_user_type` (`user_id`, `type`),
    FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 预算表
CREATE TABLE IF NOT EXISTS `budgets` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `user_id` INT NOT NULL,
    `category_id` INT DEFAULT NULL COMMENT 'NULL=总预算, 非NULL=分类预算',
    `amount` DECIMAL(12,2) NOT NULL,
    `month` VARCHAR(7) NOT NULL COMMENT '格式: 2026-05',
    `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_user_cat_month` (`user_id`, `category_id`, `month`),
    FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
