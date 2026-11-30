
-- ============================================================
-- AI 学习模块
-- 适用框架：芋道源码 Yudao
-- 数据库：MySQL 8.0+
-- 主键策略：MyBatis-Plus ASSIGN_ID（雪花算法）
--
-- 业务流程：
-- 1. 用户输入提示词
-- 2. AI 生成章节、小节大纲
-- 3. 用户编辑、删除、调整大纲
-- 4. 用户确认大纲
-- 5. AI 生成章节、小节正文
--
-- 核心数据表：
-- ai_learning_plan
-- ai_learning_chapter
-- ai_learning_section
-- ai_learning_generation
-- ============================================================


-- ============================================================
-- 1. AI 学习计划表
-- ============================================================

CREATE TABLE `ai_learning_plan` (
                                    `id` BIGINT NOT NULL COMMENT '主键',

                                    `user_id` BIGINT NOT NULL COMMENT '用户ID',

                                    `title` VARCHAR(200) NOT NULL COMMENT '学习计划名称',
                                    `original_prompt` TEXT NOT NULL COMMENT '用户原始提示词',

                                    `chapter_count` INT NOT NULL DEFAULT 5 COMMENT '计划章节数量',
                                    `section_count` INT NOT NULL DEFAULT 3 COMMENT '每章节小节数量',

                                    `content_level` TINYINT NOT NULL DEFAULT 2
                                        COMMENT '内容深度：1-大致 2-标准 3-细致 4-速通',

                                    `word_limit` INT DEFAULT NULL COMMENT '字数限制',
                                    `word_limit_scope` TINYINT NOT NULL DEFAULT 1
                                        COMMENT '字数限制范围：1-每小节 2-每章节 3-整个计划',

                                    `extra_requirements` TEXT COMMENT '额外学习要求',

                                    `outline_status` TINYINT NOT NULL DEFAULT 0
                                        COMMENT '大纲状态：0-待生成 1-生成中 2-待确认 3-已确认 4-生成失败',

                                    `content_status` TINYINT NOT NULL DEFAULT 0
                                        COMMENT '正文状态：0-待生成 1-生成中 2-已完成 3-部分完成 4-生成失败',

                                    `status` TINYINT NOT NULL DEFAULT 0
                                        COMMENT '计划状态：0-进行中 1-已完成 2-已取消',

                                    `outline_version` INT NOT NULL DEFAULT 1 COMMENT '大纲版本号',

                                    `confirmed_at` DATETIME DEFAULT NULL COMMENT '大纲确认时间',

                                    `creator` VARCHAR(64) DEFAULT '' COMMENT '创建者',
                                    `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
                                    `updater` VARCHAR(64) DEFAULT '' COMMENT '更新者',
                                    `update_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
                                        ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
                                    `deleted` BIT(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
                                    `tenant_id` BIGINT NOT NULL DEFAULT 0 COMMENT '租户编号',

                                    PRIMARY KEY (`id`),

                                    KEY `idx_user_id` (`user_id`),
                                    KEY `idx_status` (`status`),
                                    KEY `idx_outline_status` (`outline_status`),
                                    KEY `idx_user_create_time` (`user_id`, `create_time`)

) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='AI学习计划';


-- ============================================================
-- 2. AI 学习章节表
-- ============================================================

CREATE TABLE `ai_learning_chapter` (
                                       `id` BIGINT NOT NULL COMMENT '主键',

                                       `plan_id` BIGINT NOT NULL COMMENT '学习计划ID',

                                       `title` VARCHAR(200) NOT NULL COMMENT '章节标题',
                                       `description` TEXT COMMENT '章节简介',
                                       `content` LONGTEXT COMMENT '章节概述及学习目标',

                                       `sort` INT NOT NULL DEFAULT 0 COMMENT '章节排序',

                                       `status` TINYINT NOT NULL DEFAULT 0
                                           COMMENT '正文状态：0-待生成 1-生成中 2-已完成 3-生成失败',

                                       `creator` VARCHAR(64) DEFAULT '' COMMENT '创建者',
                                       `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
                                       `updater` VARCHAR(64) DEFAULT '' COMMENT '更新者',
                                       `update_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
                                           ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
                                       `deleted` BIT(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
                                       `tenant_id` BIGINT NOT NULL DEFAULT 0 COMMENT '租户编号',

                                       PRIMARY KEY (`id`),

                                       UNIQUE KEY `uk_plan_sort` (`plan_id`, `sort`),
                                       KEY `idx_plan_id` (`plan_id`),
                                       KEY `idx_status` (`status`)

) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='AI学习章节';


-- ============================================================
-- 3. AI 学习小节表
-- ============================================================

CREATE TABLE `ai_learning_section` (
                                       `id` BIGINT NOT NULL COMMENT '主键',

                                       `plan_id` BIGINT NOT NULL COMMENT '学习计划ID',
                                       `chapter_id` BIGINT NOT NULL COMMENT '所属章节ID',

                                       `title` VARCHAR(200) NOT NULL COMMENT '小节标题',
                                       `description` TEXT COMMENT '小节简介',

                                       `content` LONGTEXT COMMENT 'AI生成的完整学习正文',

                                       `key_points` JSON COMMENT '核心知识点JSON数组',

                                       `sort` INT NOT NULL DEFAULT 0 COMMENT '小节排序',

                                       `word_count` INT NOT NULL DEFAULT 0 COMMENT '实际生成字数',

                                       `status` TINYINT NOT NULL DEFAULT 0
                                           COMMENT '正文状态：0-待生成 1-生成中 2-已完成 3-生成失败',

                                       `creator` VARCHAR(64) DEFAULT '' COMMENT '创建者',
                                       `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
                                       `updater` VARCHAR(64) DEFAULT '' COMMENT '更新者',
                                       `update_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
                                           ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
                                       `deleted` BIT(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
                                       `tenant_id` BIGINT NOT NULL DEFAULT 0 COMMENT '租户编号',

                                       PRIMARY KEY (`id`),

                                       UNIQUE KEY `uk_chapter_sort` (`chapter_id`, `sort`),
                                       KEY `idx_plan_id` (`plan_id`),
                                       KEY `idx_chapter_id` (`chapter_id`),
                                       KEY `idx_status` (`status`)

) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='AI学习小节';


-- ============================================================
-- 4. AI 学习生成记录表
-- ============================================================

CREATE TABLE `ai_learning_generation` (
                                          `id` BIGINT NOT NULL COMMENT '主键',

                                          `user_id` BIGINT NOT NULL COMMENT '用户ID',
                                          `plan_id` BIGINT DEFAULT NULL COMMENT '学习计划ID',

                                          `target_type` TINYINT NOT NULL
                                              COMMENT '生成目标：1-学习计划大纲 2-章节 3-小节',

                                          `target_id` BIGINT DEFAULT NULL COMMENT '生成目标ID',

                                          `generation_type` TINYINT NOT NULL DEFAULT 1
                                              COMMENT '生成类型：1-大纲生成 2-正文生成 3-正文重新生成 4-内容扩展 5-内容优化',

                                          `request_params` JSON COMMENT '本次生成参数快照',

                                          `request_prompt` LONGTEXT COMMENT '实际发送给AI的提示词',

                                          `response_content` LONGTEXT COMMENT 'AI原始响应内容',

                                          `model_name` VARCHAR(100) DEFAULT NULL COMMENT 'AI模型名称',

                                          `input_tokens` INT NOT NULL DEFAULT 0 COMMENT '输入Token数量',
                                          `output_tokens` INT NOT NULL DEFAULT 0 COMMENT '输出Token数量',

                                          `duration_ms` BIGINT NOT NULL DEFAULT 0 COMMENT '生成耗时（毫秒）',

                                          `status` TINYINT NOT NULL DEFAULT 0
                                              COMMENT '生成状态：0-待执行 1-执行中 2-成功 3-失败',

                                          `error_message` TEXT COMMENT '失败原因',

                                          `creator` VARCHAR(64) DEFAULT '' COMMENT '创建者',
                                          `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
                                          `updater` VARCHAR(64) DEFAULT '' COMMENT '更新者',
                                          `update_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
                                              ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
                                          `deleted` BIT(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
                                          `tenant_id` BIGINT NOT NULL DEFAULT 0 COMMENT '租户编号',

                                          PRIMARY KEY (`id`),

                                          KEY `idx_user_id` (`user_id`),
                                          KEY `idx_plan_id` (`plan_id`),
                                          KEY `idx_target` (`target_type`, `target_id`),
                                          KEY `idx_generation_type` (`generation_type`),
                                          KEY `idx_status` (`status`),
                                          KEY `idx_create_time` (`create_time`)

) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='AI学习生成记录';


-- ============================================================
-- SQL 执行完成
-- ============================================================
