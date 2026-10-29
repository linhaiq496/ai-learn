package cn.start.pp.module.pms.dal.mysql.kb.library;

import cn.start.pp.framework.common.pojo.PageResult;
import cn.start.pp.framework.mybatis.core.mapper.BaseMapperX;
import cn.start.pp.framework.mybatis.core.query.LambdaQueryWrapperX;
import cn.start.pp.module.pms.controller.admin.kb.library.vo.template.PmsKnowledgeLibraryTemplatePageReqVO;
import cn.start.pp.module.pms.dal.dataobject.kb.library.PmsKnowledgeLibraryTemplateDO;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

@Mapper
public interface PmsKnowledgeLibraryTemplateMapper extends BaseMapperX<PmsKnowledgeLibraryTemplateDO> {

    default PageResult<PmsKnowledgeLibraryTemplateDO> selectPage(PmsKnowledgeLibraryTemplatePageReqVO pageReqVO) {
        return selectPage(pageReqVO, new LambdaQueryWrapperX<PmsKnowledgeLibraryTemplateDO>()
                .likeIfPresent(PmsKnowledgeLibraryTemplateDO::getName, pageReqVO.getName())
                .eq(pageReqVO.getStatus() != null, PmsKnowledgeLibraryTemplateDO::getStatus, pageReqVO.getStatus())
                .orderByAsc(PmsKnowledgeLibraryTemplateDO::getSort)
                .orderByDesc(PmsKnowledgeLibraryTemplateDO::getId));
    }

    default List<PmsKnowledgeLibraryTemplateDO> selectListByStatus(Integer status) {
        return selectList(new LambdaQueryWrapperX<PmsKnowledgeLibraryTemplateDO>()
                .eqIfPresent(PmsKnowledgeLibraryTemplateDO::getStatus, status)
                .orderByAsc(PmsKnowledgeLibraryTemplateDO::getSort)
                .orderByDesc(PmsKnowledgeLibraryTemplateDO::getId));
    }

    default PmsKnowledgeLibraryTemplateDO selectByName(String name) {
        return selectOne(PmsKnowledgeLibraryTemplateDO::getName, name);
    }

}
