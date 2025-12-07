import router from '@ohos.router';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Formula, Ingredient, Tool, PreparationStep, CookingStep, SauceIngredient } from '../models/Formula';
import { DetailViewModel } from '../viewmodel/DetailViewModel';
import { CardContainerView } from '../views/CardContainerView';
import { TagView } from '../views/TagView';
import { CircularBadgeView } from '../views/CircularBadgeView';
import { CustomNavigationBar } from '../views/CustomNavigationBar';
import { ImageUploadView } from '../views/ImageUploadView';
import { LocalImageView } from '../views/LocalImageView';
import { BottomActionAreaView, BottomActionItem } from '../views/BottomActionAreaView';
import { AppTextEnum, AppTextModifier } from '../common/AppText';
import { NavigationBarButtonConfiguration } from '../common/NavigationTypes';
import { ImageUploadService } from '../services/ImageUploadService';
import { AppLogger, LogCategory } from '../utils/AppLogger';

@Entry
@Component
struct DetailPage {
  @State detailViewModel: DetailViewModel = new DetailViewModel();
  @State scrollY: number = 0;
  @State showImagePicker: boolean = false;

  private readonly scroller: Scroller = new Scroller();

  aboutToAppear() {
    const params = router.getParams() as Record<string, Object>;
    if (params && params['formula']) {
      const rawFormula = params['formula'] as Record<string, Object>;
      const formula = Formula.fromJson(rawFormula);
      this.detailViewModel.setFormula(formula);
    }
  }

  onPageShow() {
    this.detailViewModel.refresh();
  }

  async handleChooseFromLibrary() {
    try {
      let PhotoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
      PhotoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      PhotoSelectOptions.maxSelectNumber = 1;

      let photoPicker = new photoAccessHelper.PhotoViewPicker();
      let photoSelectResult: photoAccessHelper.PhotoSelectResult = await photoPicker.select(PhotoSelectOptions);

      if (photoSelectResult.photoUris.length > 0) {
        let uri = photoSelectResult.photoUris[0];
        await this.processAndUploadImage(uri);
      }
    } catch (err) {
      let error = err as BusinessError;
      AppLogger.error(`Photo picker failed: ${error.message}`, LogCategory.UI);
    }
  }

  async processAndUploadImage(uri: string) {
    if (!this.detailViewModel.formula) return;

    try {
      let context = getContext(this) as common.UIAbilityContext;
      // 打开文件
      let file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
      let stat = fs.statSync(file.fd);
      let buffer = new ArrayBuffer(stat.size);
      fs.readSync(file.fd, buffer);
      fs.closeSync(file);

      // 上传/保存图片
      await ImageUploadService.getInstance().uploadImageForFormula(context, this.detailViewModel.formula, buffer);
      
      // 刷新数据
      await this.detailViewModel.refresh();
      
      AppLogger.info('Image selected and saved successfully', LogCategory.UI);
    } catch (err) {
      let error = err as BusinessError;
      AppLogger.error(`Process image failed: ${error.message}`, LogCategory.UI);
    }
  }

  @Builder
  ImagePickerSheet() {
    BottomActionAreaView({
      items: [
        { id: 'takePhoto', icon: $r('app.media.camera'), title: '拍照' },
        { id: 'chooseFromLibrary', icon: $r('app.media.image'), title: '从相册选取' }
      ],
      onActionTap: (id: string | number) => {
        this.showImagePicker = false;
        if (id === 'takePhoto') {
          this.detailViewModel.handleTakePhoto();
        } else if (id === 'chooseFromLibrary') {
          this.handleChooseFromLibrary();
        }
      }
    })
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // 1. Scrollable Content
      Scroll(this.scroller) {
        Column({ space: 8 }) {
          // Image Placeholder
          this.ImageSection()

          // Main Info
          Column({ space: 8 }) {
            this.NameAndTagsSection()
            this.MainIngredientsSection()
            this.SpicesSeasoningsSection()
            this.SauceSection()
            this.ToolsSection()
            this.PreparationSection()
            this.CookingStepsSection()
            this.TipsSection()
          }
          .padding({ left: 16, right: 16, bottom: 100 })
          .width('100%')
        }
        .width('100%')
      }
      .onScroll((xOffset: number, yOffset: number) => {
        this.scrollY = this.scroller.currentOffset().yOffset;
      })
      .scrollBar(BarState.Off)
      .width('100%')
      .height('100%')
      .align(Alignment.Top)
      .edgeEffect(EdgeEffect.Spring)

      // 2. Navigation Bar Overlay
      CustomNavigationBar({
        title: this.scrollY > 200 ? (this.detailViewModel.formula?.name || '') : '',
        leadingButton: {
          icon: $r('app.media.ic_chevron_left'),
          action: () => {
            router.back();
          }
        },
        isTransparent: this.scrollY < 100,
        enableTopSafeArea: true
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.background_default'))
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .bindSheet($$this.showImagePicker, this.ImagePickerSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: false,
      backgroundColor: Color.Transparent,
      showClose: false
    })
  }

  @Builder
  ImageSection() {
    Column() {
      if (this.detailViewModel.shouldShowUploadView) {
        ImageUploadView({
          onTap: () => {
            this.showImagePicker = true;
          }
        })
        .padding({ left: 16, right: 16 })
      } else {
        LocalImageView({
          imagePath: this.detailViewModel.formula?.imgpath || '',
          placeholder: '点击更换图片',
          enableZoomEffect: true,
          scrollY: this.scrollY
        })
        .width('100%')
        .aspectRatio(3/4)
        .onClick(() => {
          this.showImagePicker = true;
        })
      }
    }
    .width('100%')
  }

  @Builder
  NameAndTagsSection() {
    if (this.detailViewModel.formula) {
      CardContainerView() {
        Column({ space: 8 }) {
          Text(this.detailViewModel.formula.name)
            .attributeModifier(new AppTextModifier(AppTextEnum.NavigationTitle))
            .width('100%')
            .padding({ top: 8, bottom: 8 })

          if (this.detailViewModel.formula.tags && this.detailViewModel.formula.tags.length > 0) {
            Flex({ wrap: FlexWrap.Wrap, direction: FlexDirection.Row }) {
              ForEach(this.detailViewModel.formula.tags, (tag: string) => {
                TagView({ text: tag })
                  .margin({ right: 6, bottom: 6 })
              })
            }
          }
        }
        .padding({ top: 8, bottom: 8 })
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
    }
  }

  @Builder
  SectionTitle(icon: ResourceStr, title: string) {
    Row({ space: 8 }) {
      Image(icon)
        .width(24)
        .height(24)
        .objectFit(ImageFit.Contain)
      Text(title)
        .attributeModifier(new AppTextModifier(AppTextEnum.Title))
    }
    .padding({ top: 8, bottom: 8 })
    .width('100%')
  }

  @Builder
  ListItem(quantity: string, name: string) {
    Row() {
      Text(quantity)
        .attributeModifier(new AppTextModifier(AppTextEnum.CardTitle))
        .layoutWeight(1)
      Text(name)
        .attributeModifier(new AppTextModifier(AppTextEnum.CardTitle))
        .layoutWeight(1)
    }
    .padding({ top: 10, bottom: 10 })
    .width('100%')
  }

  @Builder
  MainIngredientsSection() {
    if (this.detailViewModel.formula && this.detailViewModel.formula.ingredients.mainIngredients.length > 0) {
      CardContainerView() {
        Column() {
          this.SectionTitle($r('app.media.icon_mainfood'), '主料')
          ForEach(this.detailViewModel.formula.ingredients.mainIngredients, (item: Ingredient) => {
            this.ListItem(item.quantity, item.name)
          })
        }
      }
    }
  }

  @Builder
  SpicesSeasoningsSection() {
    if (this.detailViewModel.formula && this.detailViewModel.formula.ingredients.spicesSeasonings.length > 0) {
      CardContainerView() {
        Column() {
          this.SectionTitle($r('app.media.icon_spices'), '配料')
          ForEach(this.detailViewModel.formula.ingredients.spicesSeasonings, (item: Ingredient) => {
            this.ListItem(item.quantity, item.name)
          })
        }
      }
    }
  }

  @Builder
  SauceSection() {
    if (this.detailViewModel.formula && this.detailViewModel.formula.ingredients.sauce.length > 0) {
      CardContainerView() {
        Column() {
          this.SectionTitle($r('app.media.icon_sauce'), '蘸料')
          ForEach(this.detailViewModel.formula.ingredients.sauce, (item: SauceIngredient) => {
            this.ListItem(item.quantity, item.name)
          })
        }
      }
    }
  }

  @Builder
  ToolsSection() {
    if (this.detailViewModel.formula && this.detailViewModel.formula.tools.length > 0) {
      CardContainerView() {
        Column() {
          this.SectionTitle($r('app.media.icon_tools'), '厨具')
          Flex({ wrap: FlexWrap.Wrap, direction: FlexDirection.Row }) {
             ForEach(this.detailViewModel.formula.tools, (tool: Tool) => {
                 Text(tool.name)
                   .attributeModifier(new AppTextModifier(AppTextEnum.CardTitle))
                   .margin({ right: 16, top: 10, bottom: 10 })
             })
          }
        }
      }
    }
  }

  @Builder
  PreparationSection() {
    if (this.detailViewModel.formula && this.detailViewModel.formula.preparation.length > 0) {
      CardContainerView() {
        Column() {
          // Using icon_prepare2 if available, else fallback
          this.SectionTitle($r('app.media.icon_prepare2'), '备菜')
          ForEach(this.detailViewModel.formula.preparation, (item: PreparationStep, index: number) => {
             Row({ space: 8 }) {
                CircularBadgeView({
                  badgeColor: $r('app.color.brand_secondary'),
                  badgeSize: 24
                }) {
                  Text(`${index + 1}`)
                    .attributeModifier(new AppTextModifier(AppTextEnum.Tag))
                }
                Text(item.details || item.step)
                  .attributeModifier(new AppTextModifier(AppTextEnum.Body))
                  .layoutWeight(1)
             }
             .padding({ top: 16, bottom: 16 })
             .width('100%')
             .alignItems(VerticalAlign.Center)
          })
        }
      }
    }
  }

  @Builder
  CookingStepsSection() {
    if (this.detailViewModel.formula && this.detailViewModel.formula.steps.length > 0) {
      CardContainerView() {
        Column() {
          this.SectionTitle($r('app.media.icon_cook2'), '料理')
          ForEach(this.detailViewModel.formula.steps, (item: CookingStep, index: number) => {
             Row({ space: 8 }) {
                CircularBadgeView({
                  badgeColor: $r('app.color.brand_secondary'),
                  badgeSize: 24
                }) {
                  Text(`${index + 1}`)
                    .attributeModifier(new AppTextModifier(AppTextEnum.Tag))
                }
                Text(item.details || item.step)
                  .attributeModifier(new AppTextModifier(AppTextEnum.Body))
                  .layoutWeight(1)
             }
             .padding({ top: 16, bottom: 16 })
             .width('100%')
             .alignItems(VerticalAlign.Center)
          })
        }
      }
    }
  }

  @Builder
  TipsSection() {
    if (this.detailViewModel.formula && this.detailViewModel.formula.tips.length > 0) {
      CardContainerView() {
        Column() {
          this.SectionTitle($r('app.media.icon_tips'), '小窍门')
          ForEach(this.detailViewModel.formula.tips, (tip: string, index: number) => {
             Row({ space: 8 }) {
                CircularBadgeView({
                  badgeColor: $r('app.color.brand_secondary'),
                  badgeSize: 24
                }) {
                  Text(`${index + 1}`)
                    .attributeModifier(new AppTextModifier(AppTextEnum.Tag))
                }
                Text(tip)
                  .attributeModifier(new AppTextModifier(AppTextEnum.Body))
                  .layoutWeight(1)
             }
             .padding({ top: 16, bottom: 16 })
             .width('100%')
             .alignItems(VerticalAlign.Center)
          })
        }
      }
    }
  }
}
