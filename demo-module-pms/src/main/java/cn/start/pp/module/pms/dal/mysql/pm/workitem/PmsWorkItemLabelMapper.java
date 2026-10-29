package cn.start.pp.module.pms.dal.mysql.pm.workitem;

import cn.start.pp.framework.mybatis.core.mapper.BaseMapperX;
import cn.start.pp.framework.mybatis.core.query.LambdaQueryWrapperX;
import cn.start.pp.module.pms.dal.dataobject.pm.workitem.PmsWorkItemLabelDO;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

@Mapper
public interface PmsWorkItemLabelMapper extends BaseMapperX<PmsWorkItemLabelDO> {

    default List<PmsWorkItemLabelDO> selectListByName(String name) {
        return selectList(new LambdaQueryWrapperX<PmsWorkItemLabelDO>()
                .likeIfPresent(PmsWorkItemLabelDO::getName, name)
                .orderByAsc(PmsWorkItemLabelDO::getCreateTime)
                .orderByAsc(PmsWorkItemLabelDO::getId));
    }

}
