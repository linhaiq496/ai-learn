package cn.start.pp.module.ai.dal.dataobject.learn;

import cn.start.pp.framework.mybatis.core.dataobject.BaseDO;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.baomidou.mybatisplus.extension.handlers.Jackson3TypeHandler;
import lombok.Data;

import java.util.Map;

/**
 * AI 学习生成记录 DO
 */
@TableName(value = "ai_learning_generation", autoResultMap = true)
@Data
public class AiLearningGenerationDO extends BaseDO {

    /**
     * 主键
     */
    @TableId(type = IdType.ASSIGN_ID)
    private Long id;
    /**
     * 用户 ID
     */
    private Long userId;
    /**
     * 学习计划 ID，关联 {@link AiLearningPlanDO#getId()}
     */
    private Long planId;
    /**
     * 生成目标：1-学习计划大纲 2-章节 3-小节
     */
    private Integer targetType;
    /**
     * 生成目标 ID，由 targetType 指定目标类型
     */
    private Long targetId;
    /**
     * 生成类型：1-大纲生成 2-正文生成 3-正文重新生成 4-内容扩展 5-内容优化
     */
    private Integer generationType;
    /**
     * 本次生成参数快照
     */
    @TableField(typeHandler = Jackson3TypeHandler.class)
    private Map<String, Object> requestParams;
    /**
     * 实际发送给 AI 的提示词
     */
    private String requestPrompt;
    /**
     * AI 原始响应内容
     */
    private String responseContent;
    /**
     * AI 模型名称
     */
    private String modelName;
    /**
     * 输入 Token 数量
     */
    private Integer inputTokens;
    /**
     * 输出 Token 数量
     */
    private Integer outputTokens;
    /**
     * 生成耗时（毫秒）
     */
    private Long durationMs;
    /**
     * 生成状态：0-待执行 1-执行中 2-成功 3-失败
     */
    private Integer status;
    /**
     * 失败原因
     */
    private String errorMessage;

}
