// ==UserScript==
// @name         Yudao-docs-view
// @namespace    none
// @version      1
// @license      MIT
// @description  Yudao-docs-view
// @author       The love you care
// @match        https://www.iocoder.cn/*
// @match        https://doc.iocoder.cn/*
// @match        https://cloud.iocoder.cn/*
// @grant        unsafeWindow
// @run-at document-end
// ==/UserScript==

(function() {
    'use strict';

    // 移除遮罩层
    const coverBody = document.querySelector('doc-dialog-layer')

    if (coverBody) {
        coverBody.remove();
    }

    // 内容区域
    const contentBody = document.querySelector(
        '#app > div.theme-container.sidebar-open.have-rightmenu > div:nth-child(5) > main > div > div.content-wrapper'
    );

    if (contentBody) {
        // 强制显示内容
        contentBody.style.setProperty('visibility', 'visible', 'important');
        contentBody.style.setProperty('height', 'calc(100vh - 200px)', 'important');
        contentBody.style.setProperty('overflow', 'auto', 'important');
    }

    // 最大高度
    const pageChild = document.querySelector('.page > *');

    if (pageChild) {
        pageChild.style.setProperty(
            'max-width',
            'calc(100vw - 500px)',
            'important'
        );
    }
    const barContent = document.querySelector('#app > div.theme-container.sidebar-open.have-rightmenu > div:nth-child(5) > main > div > div.content-wrapper > div.right-menu-wrapper')
    if(barContent){
        barContent.style.setProperty('margin-right','0','important')
    }

    const root = document.querySelector(
        '#app > div.theme-container.sidebar-open.have-rightmenu > div:nth-child(5) > main > div > div.content-wrapper'
    );

    if (!root) {
        console.error('未找到 content-wrapper');
        return;
    }

    // 1. 创建新的同级容器
    const newRoot = document.createElement('div');
    newRoot.id = 'content-wrapper-replacement';

    // 2. 复制原容器的布局样式
    newRoot.style.cssText = `
    display: block !important;
    visibility: visible !important;
    opacity: 1 !important;
    width: 100% !important;
    height: calc(100vh - 300px) !important;
    min-height: 100px;
    overflow: auto !important;
    position: relative;
    box-sizing: border-box;
  `;

    // 3. 将新容器插入原容器的同级位置
    root.parentNode.insertBefore(newRoot, root.nextSibling);

    // 4. 将原容器内的所有子节点迁移到新容器
    while (root.firstChild) {
        newRoot.appendChild(root.firstChild);
    }

    // 5. 隐藏原容器，避免空容器占位
    root.style.setProperty('display', 'none', 'important');

    console.log('迁移完成，新容器：', newRoot);

})();
