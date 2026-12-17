/*
 * Copyright (c) 2026 SwanLink (Jiangsu) Technology Development Co., LTD.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import { common, Want } from '@kit.AbilityKit';
import lazy fs from '@ohos.file.fs';
import utd from '@ohos.data.uniformTypeDescriptor';
import { Log } from '@ohos/tools/src/main/utils/Log';
import { global } from '@ohos/tools/src/main/global/Contexts';
import { UserFileManagerAccess } from '../access/UserFileManagerAccess';
import { MediaItem } from '../model/browser/photo/MediaItem';
import { UiUtil } from './UiUtil';

const TAG: string = 'ShareUtil';

/**
 * oneconnect 分享类型
 */
export enum ShareType {
  /**
   * 保存到图库
   */
  SAVE_TO_MEDIA_ASSET = 1,
  /**
   * 另存为文件
   */
  SAVE_AS_FILE = 2,
  /**
   * 另存为文件夹
   */
  SAVE_AS_FOLDER = 10
}

/**
 * oneconnect 分享数据
 */
export interface ShareData {
  utd: string;
  title: string;
  uri: string;
}

/**
 * oneconnect 分享参数
 */
export interface ShareWant {
  type: ShareType;
  data: ShareData[];
}

/**
 * 分享工具类，通过 oneconnect 完成图片/视频分享
 */
export class ShareUtil {
  public static readonly SHARE_MAX_SIZE: number = 1024 * 1024 * 1024;
  public static readonly SHARE_BUNDLE_NAME: string = 'com.ohos.oneconnect.share';
  public static readonly SHARE_ABILITY_NAME: string = 'ServiceExtAbility';

  private static getItemSize(item: MediaItem): number {
    if (Number.isFinite(item.size) && item.size > 0) {
      return item.size;
    }
    if (!item.uri || !item.uri.startsWith('file://')) {
      Log.warn(TAG, `invalid uri when get size, uri: ${item.uri}`);
      return 0;
    }
    try {
      let size: number = fs.statSync(item.uri).size;
      Log.warn(TAG, `fallback stat size: ${size}, uri: ${item.uri}`);
      return size;
    } catch (err) {
      Log.error(TAG, `stat size failed, uri: ${item.uri}, err: ${err?.message}`);
      return 0;
    }
  }

  public static share(items: MediaItem[]): void {
    let shareArr: ShareData[] = [];
    let totalSize: number = 0;
    for (let i: number = 0; i < items.length; i++) {
      let item: MediaItem = items[i];
      if (item.mediaType === UserFileManagerAccess.MEDIA_TYPE_VIDEO) {
        let videoData: ShareData = {
          utd: utd.UniformDataType.MPEG4,
          title: item.displayName,
          uri: item.uri,
        };
        shareArr.push(videoData);
        totalSize += ShareUtil.getItemSize(item);
      } else if (item.mediaType === UserFileManagerAccess.MEDIA_TYPE_IMAGE) {
        let imageData: ShareData = {
          utd: utd.UniformDataType.JPEG,
          title: item.displayName,
          uri: item.uri,
        };
        shareArr.push(imageData);
        totalSize += ShareUtil.getItemSize(item);
      }
    }
    if (shareArr.length === 0) {
      Log.warn(TAG, 'no media item to share');
      return;
    }
    if (totalSize >= ShareUtil.SHARE_MAX_SIZE) {
      Log.error(TAG, 'shared size exceeds the limit');
      UiUtil.showToast($r('app.string.number_of_shared_exceeds_the_limit_size'));
      return;
    }
    let shareWant: ShareWant = {
      type: ShareType.SAVE_TO_MEDIA_ASSET,
      data: shareArr,
    };
    try {
      let context: common.UIAbilityContext =
        AppStorage.get<common.UIAbilityContext>('photosAbilityContext') ?? global.uiAbilityContext();
      let want: Want = {
        bundleName: ShareUtil.SHARE_BUNDLE_NAME,
        abilityName: ShareUtil.SHARE_ABILITY_NAME,
        parameters: { 'shareWant': shareWant }
      };
      context.startAbility(want).then(() => {
        Log.debug(TAG, 'share success');
      }).catch((err: Error) => {
        Log.error(TAG, `share failed: ${err.message}`);
        UiUtil.showToast($r('app.string.share_failed'));
      });
    } catch (err) {
      Log.error(TAG, 'start share ability failed');
      UiUtil.showToast($r('app.string.share_failed'));
    }
  }
}
