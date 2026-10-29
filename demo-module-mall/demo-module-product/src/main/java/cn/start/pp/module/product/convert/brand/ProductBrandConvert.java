package cn.start.pp.module.product.convert.brand;

import cn.start.pp.framework.common.pojo.PageResult;
import cn.start.pp.module.product.controller.admin.brand.vo.ProductBrandCreateReqVO;
import cn.start.pp.module.product.controller.admin.brand.vo.ProductBrandRespVO;
import cn.start.pp.module.product.controller.admin.brand.vo.ProductBrandSimpleRespVO;
import cn.start.pp.module.product.controller.admin.brand.vo.ProductBrandUpdateReqVO;
import cn.start.pp.module.product.dal.dataobject.brand.ProductBrandDO;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

import java.util.List;

/**
 * 品牌 Convert
 *
 * @author 芋道源码
 */
@Mapper
public interface ProductBrandConvert {

    ProductBrandConvert INSTANCE = Mappers.getMapper(ProductBrandConvert.class);

    ProductBrandDO convert(ProductBrandCreateReqVO bean);

    ProductBrandDO convert(ProductBrandUpdateReqVO bean);

    ProductBrandRespVO convert(ProductBrandDO bean);

    List<ProductBrandSimpleRespVO> convertList1(List<ProductBrandDO> list);

    List<ProductBrandRespVO> convertList(List<ProductBrandDO> list);

    PageResult<ProductBrandRespVO> convertPage(PageResult<ProductBrandDO> page);

}
