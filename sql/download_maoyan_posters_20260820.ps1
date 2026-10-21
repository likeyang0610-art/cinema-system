$ErrorActionPreference = 'Stop'
$posterDirectory = 'D:\Codex\cinema-system\frontend\public\posters'

$posters = @(
  @{ File = 'maoyan-14.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b777e14dc8beb24efa367ca77fadc00.jpg' },
  @{ File = 'maoyan-15.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b7bf877e82bf4ea94b3f71a8b7fea1c.JPG' },
  @{ File = 'maoyan-16.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfbf8ea41fae374cf631bc8007abaec.jpg' },
  @{ File = 'maoyan-17.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf8d3e32fa46c735b4d294ad4ea03ec.jpeg' },
  @{ File = 'maoyan-18.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf25c5c277e13f673a74ca10aab61aa.jpg' },
  @{ File = 'maoyan-19.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf5be6e380141faee898ed10848fd46.jpg' },
  @{ File = 'maoyan-20.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b76e38d3bd6d3d693825a264ee94987.jpg' },
  @{ File = 'maoyan-21.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf3d6e325be715d5e0cd579fa57200d.jpg' },
  @{ File = 'maoyan-22.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf6e3e325c294a18b81606da352c5a7.jpeg' },
  @{ File = 'maoyan-23.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf9a1c8b494814dcc73664c8301fd97.jpg' },
  @{ File = 'maoyan-24.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b78015c2ea403cbc5a590947f64d171.jpg' },
  @{ File = 'maoyan-25.png'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf4ea77e1fae4ea92f0086d30141064.png' },
  @{ File = 'maoyan-26.png'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfb786e325ce6cb46e03c3442bb2fff.png' },
  @{ File = 'maoyan-27.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b73d677e5c296e385067b309d5f9fc6.jpg' },
  @{ File = 'maoyan-28.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf25c8d3392a77e1145c96e0403d1fe.jpg' },
  @{ File = 'maoyan-29.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b7e324a1bd6dfa46eb7fa48a410fc62.jpg' },
  @{ File = 'maoyan-30.jpg'; Url = 'https://p0.pipi.cn/mediaplus/bigdata_mmdb_mmdbtask/e42958bf6e39a13de23de206a77aca44a93d4.jpg' },
  @{ File = 'maoyan-31.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e4295825e324a1f87b4a18b147a6c45ae49b2.jpg' },
  @{ File = 'maoyan-32.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfe32e323e79374ce31039ddb9182ef.jpg' },
  @{ File = 'maoyan-33.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bf8d3e32160d1fae897e2eb0121e74b.jpg' },
  @{ File = 'maoyan-34.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e429583d4948d34a18374ccd8eb7e933d55b9.jpg' },
  @{ File = 'maoyan-35.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b78d34a13d6972a9902a762def8db36.JPG' },
  @{ File = 'maoyan-36.jpg'; Url = 'https://p0.pipi.cn/mmdb/fb7386022fff2a67cb3139add387bbd1f9799.jpg' },
  @{ File = 'maoyan-37.jpg'; Url = 'https://p0.pipi.cn/basicdata/54ecde2f06dbe107acaf33dada53654c704a1.jpg' },
  @{ File = 'maoyan-38.jpg'; Url = 'https://p0.pipi.cn/basicdata/54ecde2fc7e8d3ddd211e5f2598e3836fb380.jpg' },
  @{ File = 'maoyan-39.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b784577e5c2972a97b68106c114e73f.jpg' },
  @{ File = 'maoyan-40.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958bfe3214d3e79392a274a665650befac.jpeg' },
  @{ File = 'maoyan-41.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e429585bb786e325cb9fd1f4e0788826bc702.jpg' },
  @{ File = 'maoyan-42.jpg'; Url = 'https://p0.pipi.cn/mediaplus/friday_image_fe/e42958b7f8715db7863d69a8321d61fcee576.jpg' },
  @{ File = 'maoyan-43.jpg'; Url = 'https://p0.pipi.cn/mediaplus/bigdata_mmdb_mmdbtask/e42958bfbf8ea4b24e392a17e0d230917cd62.jpg' },
  @{ File = 'maoyan-44.jpg'; Url = 'https://p0.pipi.cn/basicdata/54ecde2fc690e111e571f7ff2261d1306f56c.jpg' },
  @{ File = 'maoyan-45.jpg'; Url = 'https://p0.pipi.cn/basicdata/54ecde2fc690e1300b338fef52c4e3ebb8ee7.jpg' }
)

foreach ($poster in $posters) {
  $destination = Join-Path $posterDirectory $poster.File
  $imageUrl = "$($poster.Url)?imageView2/1/w/640/h/880"
  Invoke-WebRequest -Uri $imageUrl -OutFile $destination -UseBasicParsing `
    -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/140.0 Safari/537.36' `
    -Headers @{ Referer = 'https://www.maoyan.com/' }
  Write-Host "Downloaded $($poster.File)"
}

Write-Host "Downloaded $($posters.Count) Maoyan posters to $posterDirectory"
