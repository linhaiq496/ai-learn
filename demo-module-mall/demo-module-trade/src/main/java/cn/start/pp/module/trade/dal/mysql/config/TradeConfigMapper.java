package cn.start.pp.module.trade.dal.mysql.config;

import cn.start.pp.framework.mybatis.core.mapper.BaseMapperX;
import cn.start.pp.module.trade.dal.dataobject.config.TradeConfigDO;
import org.apache.ibatis.annotations.Mapper;

/**
 * 交易中心配置 Mapper
 *
 * @author owen
 */
@Mapper
public interface TradeConfigMapper extends BaseMapperX<TradeConfigDO> {

}
