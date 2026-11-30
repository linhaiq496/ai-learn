package cn.start.pp.module.ai.dal.dataobject.learn;

import cn.start.pp.framework.mybatis.core.dataobject.BaseDO;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * AI 学习计划 DO
 */
@TableName("ai_learning_plan")
@Data
public class AiLearningPlanDO extends BaseDO {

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
     * 学习计划名称
     */
    private String title;
    /**
     * 用户原始提示词
     */
    private String originalPrompt;
    /**
     * 计划章节数量
     */
    private Integer chapterCount;
    /**
     * 每章节小节数量
     */
    private Integer sectionCount;
    /**
     * 内容等级：1-大致 2-标准 3-细致 4-速通
     */
    private Integer contentLevel;
    /**
     * 字数限制
     */
    private Integer wordLimit;
    /**
     * 字数限制范围：1-每小节 2-每章节 3-整个计划
     */
    private Integer wordLimitScope;
    /**
     * 额外学习要求
     */
    private String extraRequirements;
    /**
     * 大纲状态：0-待生成 1-生成中 2-待确认 3-已确认 4-生成失败
     */
    private Integer outlineStatus;
    /**
     * 正文状态：0-待生成 1-生成中 2-已完成 3-部分完成 4-生成失败
     */
    private Integer contentStatus;
    /**
     * 计划状态：0-进行中 1-已完成 2-已取消
     */
    private Integer status;
    /**
     * 大纲版本号
     */
    private Integer outlineVersion;
    /**
     * 大纲确认时间
     */
    private LocalDateTime confirmedAt;

}
