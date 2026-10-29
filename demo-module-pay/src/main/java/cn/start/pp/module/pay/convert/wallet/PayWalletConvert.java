package cn.start.pp.module.pay.convert.wallet;

import cn.start.pp.framework.common.pojo.PageResult;
import cn.start.pp.module.pay.controller.admin.wallet.vo.wallet.PayWalletRespVO;
import cn.start.pp.module.pay.controller.app.wallet.vo.wallet.AppPayWalletRespVO;
import cn.start.pp.module.pay.dal.dataobject.wallet.PayWalletDO;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper
public interface PayWalletConvert {

    PayWalletConvert INSTANCE = Mappers.getMapper(PayWalletConvert.class);

    AppPayWalletRespVO convert(PayWalletDO bean);

    PayWalletRespVO convert02(PayWalletDO bean);

    PageResult<PayWalletRespVO> convertPage(PageResult<PayWalletDO> page);

}
