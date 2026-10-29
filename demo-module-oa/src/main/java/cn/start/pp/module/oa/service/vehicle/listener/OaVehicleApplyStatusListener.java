package cn.start.pp.module.oa.service.vehicle.listener;

import cn.start.pp.module.oa.service.vehicle.OaVehicleApplyService;
import cn.start.pp.module.oa.enums.BpmModelConstants;

import cn.start.pp.module.bpm.api.event.BpmProcessInstanceStatusEvent;
import jakarta.annotation.Resource;
import org.springframework.stereotype.Component;
import cn.start.pp.module.bpm.api.event.BpmProcessInstanceStatusEventListener;

/**
 * 用车申请审批结果监听器
 *
 * @author 芋道源码
 */
@Component
public class OaVehicleApplyStatusListener extends BpmProcessInstanceStatusEventListener {

    @Resource
    private OaVehicleApplyService vehicleApplyService;

    @Override
    protected String getProcessDefinitionKey() {
        return BpmModelConstants.VEHICLE_APPLY;
    }

    @Override
    protected void onEvent(BpmProcessInstanceStatusEvent event) {
        vehicleApplyService.updateVehicleApplyStatus(Long.parseLong(event.getBusinessKey()), event.getStatus());
    }

}
