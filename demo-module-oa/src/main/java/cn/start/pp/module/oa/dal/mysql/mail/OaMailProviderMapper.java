package cn.start.pp.module.oa.dal.mysql.mail;

import cn.start.pp.framework.mybatis.core.mapper.BaseMapperX;
import cn.start.pp.framework.mybatis.core.query.LambdaQueryWrapperX;
import cn.start.pp.module.oa.dal.dataobject.mail.OaMailProviderDO;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

/**
 * OA 企业邮箱服务配置 Mapper
 *
 * @author 芋道源码
 */
@Mapper
public interface OaMailProviderMapper extends BaseMapperX<OaMailProviderDO> {

    default List<OaMailProviderDO> selectListByStatus(Integer status) {
        return selectList(new LambdaQueryWrapperX<OaMailProviderDO>()
                .eqIfPresent(OaMailProviderDO::getStatus, status)
                .orderByAsc(OaMailProviderDO::getId));
    }

}
