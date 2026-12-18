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
import lazy { Log } from '@ohos/tools/src/main/utils/Log';
import type { BroadCast } from '../../utils/BroadCast';
import lazy { SelectManager } from '../../model/browser/SelectManager';
import lazy { MediaItem } from '../../model/browser/photo/MediaItem';
import lazy { Action } from '../browserOperation/Action';
import lazy { MenuContext } from '../browserOperation/MenuContext';
import lazy { ActionRegister } from './ActionRegister';
import lazy { BrowserControlInterface } from '../../interface/BrowserControlInterface';
import lazy { ActionButtonProp, DefaultActionButtonProp } from './ActionButton';
import lazy { ActionModel, ActionViewModel, MenuConstants, ParamsWrapper } from './Menu';
import lazy { ShareUtil } from '../../utils/ShareUtil';
import lazy { UiUtil } from '../../utils/UiUtil';
import lazy { Constants } from '../../model/common/Constants';

const TAG: string = 'ShareAction';

@Observed
export class ShareActionProp extends DefaultActionButtonProp {
  public action = Action.SHARE;
  public icon = Action.SHARE.iconRes;
  public text = Action.SHARE.textRes;
  public labelInfo = Action.SHARE.shortKey;
  public key = 'ActionButton_' + Action.SHARE.componentKey;
}

export class ShareActionRegister extends ActionRegister {

  public getActions(): Action[] {
    return [Action.SHARE];
  }

  protected buildViewModel(action: Action, params: ParamsWrapper): ActionViewModel | undefined {
    return new ShareActionViewModel();
  }

  protected buildModel(action: Action, params: ParamsWrapper): ActionModel | undefined {
    let currentPhoto: BrowserControlInterface | undefined =
      params.get<BrowserControlInterface>(MenuConstants.KEY_BROWSER_CONTROLLER);
    return {
      produce: () => {
        let menuContext: MenuContext = new MenuContext();
        menuContext
          .withSelectManager(params.get<SelectManager>(MenuConstants.KEY_SELECTION_MANAGER))
          .withMediaItem(currentPhoto?.getCurrentPhoto())
          .withBroadCast(params.get<BroadCast>(MenuConstants.KEY_BROADCAST));
        menuContext.set(ShareActionViewModel.KEY_MEDIA_ITEM, currentPhoto?.getCurrentPhoto());
        return menuContext;
      }
    };
  }

  public buildViewProp(action: Action, params: ParamsWrapper): ActionButtonProp {
    return new ShareActionProp();
  }
}

export class ShareActionViewModel implements ActionViewModel {
  public static readonly KEY_MEDIA_ITEM: string = MenuConstants.KEY_MEDIA_ITEM;

  public doAction(menuContext?: MenuContext): void {
    if (!menuContext) {
      Log.error(TAG, 'invalid menuContext');
      return;
    }
    let manager: SelectManager | undefined =
      menuContext.get<SelectManager>(MenuConstants.KEY_SELECTION_MANAGER) ?? menuContext.selectManager;
    let item: MediaItem | undefined =
      menuContext.get<MediaItem>(ShareActionViewModel.KEY_MEDIA_ITEM) ?? menuContext.mediaItem;
    if (!manager && !item) {
      Log.error(TAG, 'invalid selectManager and item');
      return;
    }
    if (manager && !item) {
      let count: number = manager.getSelectedCount();
      if (count <= 0) {
        Log.error(TAG, 'no selected item');
        return;
      }
      if (count > Constants.DEFAULT_MAX_SHARE_COUNT) {
        Log.error(TAG, 'share count exceeds limit');
        UiUtil.showToast($r('app.string.number_of_shared_exceeds_the_limit_tips'));
        return;
      }
      manager.getSelectedItems((items: MediaItem[]): void => {
        ShareUtil.share(items);
      });
      return;
    }
    if (item) {
      Log.info(TAG, 'doAction single share');
      ShareUtil.share([item]);
      return;
    }
    Log.error(TAG, 'invalid selectManager and item');
  }
}
