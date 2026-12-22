# covers Specification

## Purpose
TBD - created by archiving change add-covers. Update Purpose after archive.
## Requirements
### Requirement: 自动封面
没有封面的合集 SHALL 尝试从其前 3 个文件中自动获取封面；取不到时显示由书名排成的书封，且不影响加书与播放。同一本书的书封 MUST 始终相同；小尺寸（底部播放条等）只显示首字。

#### Scenario: 带内嵌封面的 mp3
- **WHEN** 用户加入一本 mp3 带内嵌专辑图的有声书
- **THEN** 书架上稍后显示该专辑图

#### Scenario: 视频课程
- **WHEN** 用户加入一门视频课程
- **THEN** 书架显示视频中的一帧作为封面

#### Scenario: 没有封面的中文书
- **WHEN** 一本中文书名的书取不到任何封面
- **THEN** 书架显示竖排书名的书封，书名过长时截断并以省略号结尾，不溢出

### Requirement: 手动更换封面
用户 SHALL 能在详情页从相册选一张图作为封面，且无需授予任何权限；手动封面优先于自动封面。

#### Scenario: 更换封面
- **WHEN** 用户在详情页选「更换封面」并挑选一张图片
- **THEN** 书架、详情、播放页立即显示新封面

