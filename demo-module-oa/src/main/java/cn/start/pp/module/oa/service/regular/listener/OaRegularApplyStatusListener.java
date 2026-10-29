package cn.start.pp.module.oa.service.regular.listener;

import cn.start.pp.module.bpm.api.event.BpmProcessInstanceStatusEvent;
import cn.start.pp.module.bpm.api.event.BpmProcessInstanceStatusEventListener;
import cn.start.pp.module.oa.enums.BpmModelConstants;
import cn.start.pp.module.oa.service.regular.OaRegularApplyService;
import jakarta.annotation.Resource;
import org.springframework.stereotype.Component;

/**
 * 转正申请审批结果监听器
 *
 * @author 芋道源码
 */
@Component
public class OaRegularApplyStatusListener extends BpmProcessInstanceStatusEventListener {

    @Resource
    private OaRegularApplyService regularApplyService;

    @Override
    protected String getProcessDefinitionKey() {
        return BpmModelConstants.REGULAR_APPLY;
    }

    @Override
    protected void onEvent(BpmProcessInstanceStatusEvent event) {
        regularApplyService.updateRegularApplyStatus(Long.valueOf(event.getBusinessKey()), event.getStatus());
    }

}
