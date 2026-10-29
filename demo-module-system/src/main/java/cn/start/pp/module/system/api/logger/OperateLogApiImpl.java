package cn.start.pp.module.system.api.logger;

import cn.start.pp.framework.common.pojo.PageResult;
import cn.start.pp.framework.common.util.object.BeanUtils;
import cn.start.pp.framework.common.biz.system.logger.dto.OperateLogCreateReqDTO;
import cn.start.pp.module.system.api.logger.dto.OperateLogPageReqDTO;
import cn.start.pp.module.system.api.logger.dto.OperateLogRespDTO;
import cn.start.pp.module.system.dal.dataobject.logger.OperateLogDO;
import cn.start.pp.module.system.service.logger.OperateLogService;
import org.dromara.core.trans.anno.TransMethodResult;
import jakarta.annotation.Resource;
import org.springframework.stereotype.Service;
import org.springframework.validation.annotation.Validated;

/**
 * 操作日志 API 实现类
 *
 * @author 芋道源码
 */
@Service
@Validated
public class OperateLogApiImpl implements OperateLogApi {

    @Resource
    private OperateLogService operateLogService;

    @Override
    public void createOperateLog(OperateLogCreateReqDTO createReqDTO) {
        operateLogService.createOperateLog(createReqDTO);
    }

    @Override
    @TransMethodResult
    public PageResult<OperateLogRespDTO> getOperateLogPage(OperateLogPageReqDTO pageReqDTO) {
        PageResult<OperateLogDO> operateLogPage = operateLogService.getOperateLogPage(pageReqDTO);
        return BeanUtils.toBean(operateLogPage, OperateLogRespDTO.class);
    }

}
