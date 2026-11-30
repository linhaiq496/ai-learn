package cn.start.pp.module.ai.dal.dataobject.learn;

import cn.start.pp.framework.mybatis.core.dataobject.BaseDO;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

/**
 * AI 学习章节 DO
 */
@TableName("ai_learning_chapter")
@Data
public class AiLearningChapterDO extends BaseDO {

    /**
     * 主键
     */
    @TableId(type = IdType.ASSIGN_ID)
    private Long id;
    /**
     * 学习计划 ID，关联 {@link AiLearningPlanDO#getId()}
     */
    private Long planId;
    /**
     * 章节标题
     */
    private String title;
    /**
     * 章节简介
     */
    private String description;
    /**
     * 章节概述及学习目标
     */
    private String content;
    /**
     * 章节排序
     */
    private Integer sort;
    /**
     * 正文状态：0-待生成 1-生成中 2-已完成 3-生成失败
     */
    private Integer status;

}
