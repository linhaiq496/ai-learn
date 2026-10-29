package cn.start.pp.module.mes.dal.mysql.wm.transaction;

import cn.start.pp.framework.mybatis.core.mapper.BaseMapperX;
import cn.start.pp.module.mes.dal.dataobject.wm.transaction.MesWmTransactionDO;
import org.apache.ibatis.annotations.Mapper;

/**
 * MES 库存事务流水 Mapper
 */
@Mapper
public interface MesWmTransactionMapper extends BaseMapperX<MesWmTransactionDO> {

}
