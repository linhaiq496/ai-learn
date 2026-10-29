package cn.start.pp.module.pay.convert.wallet;

import cn.start.pp.framework.common.pojo.PageResult;
import cn.start.pp.module.pay.controller.admin.wallet.vo.transaction.PayWalletTransactionRespVO;
import cn.start.pp.module.pay.controller.app.wallet.vo.transaction.AppPayWalletTransactionRespVO;
import cn.start.pp.module.pay.dal.dataobject.wallet.PayWalletTransactionDO;
import cn.start.pp.module.pay.service.wallet.bo.WalletTransactionCreateReqBO;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper
public interface PayWalletTransactionConvert {

    PayWalletTransactionConvert INSTANCE = Mappers.getMapper(PayWalletTransactionConvert.class);

    PageResult<PayWalletTransactionRespVO> convertPage2(PageResult<PayWalletTransactionDO> page);

    PayWalletTransactionDO convert(WalletTransactionCreateReqBO bean);

}
