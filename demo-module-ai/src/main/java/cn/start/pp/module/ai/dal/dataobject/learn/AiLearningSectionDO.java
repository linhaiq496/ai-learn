package cn.start.pp.module.ai.dal.dataobject.learn;

import cn.start.pp.framework.mybatis.core.dataobject.BaseDO;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.baomidou.mybatisplus.extension.handlers.Jackson3TypeHandler;
import lombok.Data;

import java.util.List;

/**
 * AI 学习小节 DO
 */
@TableName(value = "ai_learning_section", autoResultMap = true)
@Data
public class AiLearningSectionDO extends BaseDO {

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
     * 所属章节 ID，关联 {@link AiLearningChapterDO#getId()}
     */
    private Long chapterId;
    /**
     * 小节标题
     */
    private String title;
    /**
     * 小节简介
     */
    private String description;
    /**
     * AI 生成的完整学习正文
     */
    private String content;
    /**
     * 核心知识点 JSON 数组
     */
    @TableField(typeHandler = Jackson3TypeHandler.class)
    private List<String> keyPoints;
    /**
     * 小节排序
     */
    private Integer sort;
    /**
     * 实际生成字数
     */
    private Integer wordCount;
    /**
     * 正文状态：0-待生成 1-生成中 2-已完成 3-生成失败
     */
    private Integer status;

}
