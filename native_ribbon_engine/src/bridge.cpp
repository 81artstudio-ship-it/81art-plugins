#include "bridge.h"
#include <QtWidgets/QApplication>
#include <QtWidgets/QMainWindow>
#include <QtWidgets/QToolBar>
#include <QtWidgets/QToolButton>
#include <QtWidgets/QHBoxLayout>
#include <QtWidgets/QVBoxLayout>
#include <QtWidgets/QLabel>
#include <QtWidgets/QLineEdit>
#include <QtWidgets/QScrollArea>
#include <QtWidgets/QScrollBar>
#include <QtWidgets/QSizePolicy>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QJsonArray>
#include <QtCore/QPointer>
#include <QtCore/QQueue>
#include <QtCore/QVector>
#include <QtCore/QThread>
#include <QtCore/QRegularExpression>
#include <QtCore/QByteArray>
#include <QtGui/QPixmap>
#include <QtGui/QIcon>
#include <QtGui/QWheelEvent>
#include <QtGui/QPalette>
#include <QtGui/QColor>
#include <QtGui/QPainter>
#include <QtGui/QImageReader>
#include <QtCore/QBuffer>
#include <QtCore/QSignalBlocker>
#include <QtCore/QTimer>
#include <QtWidgets/QLayout>
#include <algorithm>
#include <cstring>
#if defined(_WIN32)
# define NOMINMAX
# include <windows.h>
#endif

namespace {
constexpr int LIMIT = 2*1024*1024;
constexpr auto NAME = "ART81_NativeRibbon_2026";
QPointer<QMainWindow> host;
QPointer<QToolBar> bar, firstBelow;
QPointer<QWidget> panel, tabs, toolRow, bottomRow;
QPointer<QToolButton> compactButton, iconOnlyButton;
bool iconsOnly=false;
QPointer<QLineEdit> search;
QPointer<QHBoxLayout> tabLayout, toolLayout;
QPointer<QScrollArea> tabScroll, toolScroll;
// Explicit per-widget palette and paint targets prevent the host's light theme
// from leaking through QScrollArea viewports or the empty space after tabs.
void darkSurface(QWidget* widget) {
    if(!widget)return;
    auto palette=widget->palette();
    const QColor bg(QStringLiteral("#191a1e")),fg(QStringLiteral("#f4f4f7"));
    for(auto group:{QPalette::Active,QPalette::Inactive,QPalette::Disabled}){
        palette.setColor(group,QPalette::Window,bg);palette.setColor(group,QPalette::Base,bg);
        palette.setColor(group,QPalette::Button,bg);palette.setColor(group,QPalette::WindowText,fg);
    }
    widget->setPalette(palette);widget->setAutoFillBackground(true);widget->setAttribute(Qt::WA_StyledBackground,true);
}
// Hidden scrollbars preserve the full vertical space for icons. Arrow buttons
// and the mouse wheel still traverse every command, including at narrow widths.
class HorizontalRail final : public QScrollArea {
public:
    explicit HorizontalRail(QWidget* parent):QScrollArea(parent) {
        setWidgetResizable(true);setHorizontalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
        setVerticalScrollBarPolicy(Qt::ScrollBarAlwaysOff);setFrameShape(QFrame::NoFrame);
        setSizePolicy(QSizePolicy::Expanding,QSizePolicy::Expanding);setMinimumWidth(0);
    }
    QSize minimumSizeHint() const override { return QSize(32,30); }
protected:
    void wheelEvent(QWheelEvent* e) override {
        auto* b=horizontalScrollBar();
        if(!b||b->maximum()==0){e->ignore();return;}
        const auto px=e->pixelDelta(), a=e->angleDelta();
        const int delta=!px.isNull() ? (px.x()!=0?px.x():px.y()) : (a.x()!=0?a.x():a.y());
        if(delta){b->setValue(b->value()-delta);e->accept();}else e->ignore();
    }
};
QJsonObject catalog;
QQueue<QByteArray> events;
QString activeGroup = QStringLiteral("all");
QByteArray status = "not attached";
bool addedBreak = false;
bool onUiThread() { return qApp && qApp->thread() == QThread::currentThread(); }
int fail(const char* why) { status=why; return 0; }
int writeBytes(const QByteArray& s,char* out,int cap) {
    if(!out||cap<=s.size()) return -1;
    std::memcpy(out,s.constData(),static_cast<size_t>(s.size()));out[s.size()]='\0';return s.size();
}
void queue(const QString& action,const QString& id={}) {
    if(events.size()>=128) return;
    QJsonObject value{{"action",action},{"id",id}};
    events.enqueue(QJsonDocument(value).toJson(QJsonDocument::Compact));
}
void clear(QLayout* l) {
    while(auto* i=l->takeAt(0)) { if(auto* w=i->widget()) { w->hide(); w->deleteLater(); } delete i; }
}
QToolButton* button(QString label,const QString& tip, QWidget* parent) {
    auto* b=new QToolButton(parent);b->setText(label);b->setToolTip(tip);b->setAutoRaise(false);return b;
}
QScrollArea* addRail(QHBoxLayout* parentLayout,QWidget* parent,const QString& prefix,QWidget*& content,QHBoxLayout*& row) {
    auto* prev=button({},QString::fromUtf8("Cuộn sang trái"),parent);
    auto* next=button({},QString::fromUtf8("Cuộn sang phải"),parent);
    prev->setObjectName(prefix+"Prev");next->setObjectName(prefix+"Next");
    prev->setText(QString::fromUtf8("‹"));next->setText(QString::fromUtf8("›"));
    prev->setFixedWidth(22);next->setFixedWidth(22);prev->setMinimumHeight(28);next->setMinimumHeight(28);
    prev->setAutoRepeat(true);next->setAutoRepeat(true);
    auto* scroll=new HorizontalRail(parent);scroll->setObjectName(prefix+"Rail");
    darkSurface(scroll);scroll->viewport()->setObjectName(prefix+"Viewport");darkSurface(scroll->viewport());
    content=new QWidget(scroll);content->setObjectName(prefix+"Content");darkSurface(content);content->setSizePolicy(QSizePolicy::Minimum,QSizePolicy::Preferred);
    row=new QHBoxLayout(content);row->setContentsMargins(0,0,0,0);row->setSpacing(3);row->setSizeConstraint(QLayout::SetMinimumSize);
    scroll->setWidget(content);darkSurface(scroll->viewport());darkSurface(content);parentLayout->addWidget(prev);parentLayout->addWidget(scroll,1);parentLayout->addWidget(next);
    auto* sb=scroll->horizontalScrollBar();
    auto sync=[=]{prev->setEnabled(sb->value()>sb->minimum());next->setEnabled(sb->value()<sb->maximum());};
    QObject::connect(sb,&QScrollBar::rangeChanged,parent,[=](int,int){sync();});
    QObject::connect(sb,&QScrollBar::valueChanged,parent,[=](int){sync();});
    QObject::connect(prev,&QToolButton::clicked,parent,[=]{sb->setValue(sb->value()-std::max(80,scroll->viewport()->width()*2/3));});
    QObject::connect(next,&QToolButton::clicked,parent,[=]{sb->setValue(sb->value()+std::max(80,scroll->viewport()->width()*2/3));});
    sync();return scroll;
}
QString normalized(QString s) {
    s=s.toCaseFolded().normalized(QString::NormalizationForm_D);s.remove(QRegularExpression("\\p{Mn}")); s.replace(QChar(0x0111),QChar('d'));return s;
}
bool isFavorite(const QString& id) {
    for(auto f:catalog.value("favorites").toArray()) if(f.toString()==id) return true;return false;
}
QIcon iconFrom(const QString& src) {
    // Only in-memory image data; never load arbitrary paths/URLs in the bridge.
    if(src.size()>180000)return {};
    const auto at=src.indexOf(QStringLiteral(";base64,"));
    if(at<0||!src.startsWith("data:image/"))return {};
    const auto type=src.mid(11,at-11);
    QByteArray format;
    if(type=="png")format="PNG";else if(type=="svg+xml")format="SVG";
    else if(type=="jpeg")format="JPEG";else if(type=="bmp")format="BMP";else if(type=="gif")format="GIF";else return {};
    QByteArray raw=QByteArray::fromBase64(src.mid(at+8).toLatin1());
    if(raw.isEmpty()||raw.size()>131072)return {};
    QBuffer buffer(&raw);if(!buffer.open(QIODevice::ReadOnly))return {};
    QImageReader reader(&buffer,format);const auto size=reader.size();
    const int maxSide=format=="SVG"?2048:256;
    if(!size.isValid()||size.width()>maxSide||size.height()>maxSide)return {};
    if(format=="SVG")reader.setScaledSize(size.scaled(32,32,Qt::KeepAspectRatio));
    const auto image=reader.read();if(image.isNull()||image.width()>256||image.height()>256)return {};
    return QIcon(QPixmap::fromImage(image));
}
QIcon monogramIcon(const QString& label) {
    // No missing or unsupported icons become invisible in icon-only mode.
    QPixmap pm(32,32);pm.fill(Qt::transparent);QPainter p(&pm);
    p.setRenderHint(QPainter::Antialiasing);p.setPen(QColor("#696b72"));p.setBrush(QColor("#292b32"));p.drawRoundedRect(QRectF(2,2,28,28),5,5);
    QString initials;const auto words=label.simplified().split(' ',Qt::SkipEmptyParts);
    if(words.size()>=2)initials=words[0].left(1)+words[1].left(1);else initials=label.left(2);
    QFont font=p.font();font.setPixelSize(12);font.setBold(true);p.setFont(font);p.setPen(QColor("#f4a0a8"));p.drawText(QRect(0,0,32,32),Qt::AlignCenter,initials.toUpper());p.end();return QIcon(pm);
}
void setIconOnly(bool enabled) {
    iconsOnly=enabled;
    if(!iconOnlyButton)return;
    const QSignalBlocker blocker(iconOnlyButton);iconOnlyButton->setChecked(enabled);
    iconOnlyButton->setText(enabled?QString::fromUtf8("Hiện tên"):QString::fromUtf8("Chỉ icon"));
    iconOnlyButton->setToolTip(enabled?QString::fromUtf8("Hiện icon và tên công cụ"):QString::fromUtf8("Chỉ hiện icon công cụ"));
}
void setCompact(bool compact) {
    if(!panel||!bottomRow||!compactButton)return;
    bottomRow->setVisible(!compact);
    panel->setFixedHeight(compact?38:86);
    const QSignalBlocker blocker(compactButton);
    compactButton->setChecked(compact);
    compactButton->setText(compact?QString::fromUtf8("▼"):QString::fromUtf8("▲"));
    compactButton->setToolTip(compact?QString::fromUtf8("Mở rộng thanh công cụ"):QString::fromUtf8("Thu gọn thanh công cụ"));
    panel->updateGeometry();if(bar)bar->updateGeometry();
}
void renderTools() {
    if(!toolLayout||!toolRow||!search)return;
    const int prior=toolScroll?toolScroll->horizontalScrollBar()->value():0;
    clear(toolLayout); const QString query=normalized(search->text().trimmed());
    const bool blocked=catalog.value("blocked").toBool(false);
    for(const auto v:catalog.value("tools").toArray()){
        const QJsonObject t=v.toObject();const QString id=t.value("id").toString(), group=t.value("group").toString(), label=t.value("label").toString(), tip=t.value("tooltip").toString();
        if(id.isEmpty()||label.isEmpty()) continue;
        if(query.isEmpty()) { if(activeGroup!="all" && (activeGroup=="favorites" ? !isFavorite(id) : group!=activeGroup))continue; }
        else if(!normalized(label+" "+tip+" "+id).contains(query))continue;
        QString fullTip=label;if(!tip.isEmpty()&&tip!=label)fullTip+="\n"+tip;
        if(iconsOnly)fullTip+=QString::fromUtf8("\nChuột phải: thêm/bỏ yêu thích");
        auto* cmd=button(label,fullTip,toolRow);cmd->setObjectName("art81Command");cmd->setProperty("toolId",id);cmd->setAccessibleName(label);
        auto image=iconFrom(t.value("preferred_icon").toString());if(image.isNull())image=iconFrom(t.value("icon").toString());
        if(image.isNull()&&iconsOnly)image=monogramIcon(label);
        cmd->setToolButtonStyle(iconsOnly?Qt::ToolButtonIconOnly:Qt::ToolButtonTextBesideIcon);cmd->setIcon(image);cmd->setIconSize(QSize(23,23));cmd->setMinimumHeight(34);
        cmd->setProperty("art81Active",t.value("checked").toBool(false));cmd->setProperty("art81Favorite",iconsOnly&&isFavorite(id));
        cmd->setEnabled(!blocked&&t.value("enabled").toBool(false));
        if(iconsOnly){cmd->setFixedWidth(34);cmd->setContextMenuPolicy(Qt::CustomContextMenu);QObject::connect(cmd,&QToolButton::customContextMenuRequested,panel,[id](const QPoint&){queue("favorite",id);});}
        QObject::connect(cmd,&QToolButton::clicked,panel,[id]{queue("invoke",id);});toolLayout->addWidget(cmd);
        if(!iconsOnly){auto* fav=button(isFavorite(id)?QString::fromUtf8("★"):QString::fromUtf8("☆"),QString::fromUtf8("Yêu thích"),toolRow);
        fav->setObjectName("art81FavoriteButton");fav->setMinimumHeight(32);QObject::connect(fav,&QToolButton::clicked,panel,[id]{queue("favorite",id);});toolLayout->addWidget(fav);}
    }
    toolLayout->addStretch();toolLayout->activate();toolRow->updateGeometry();
    if(toolScroll)toolScroll->horizontalScrollBar()->setValue(prior);
}
void renderTabs() {
    if(!tabLayout||!tabs)return;clear(tabLayout);
    QVector<QPair<QString,QString>> groups={{"all",QString::fromUtf8("Tất cả")}};
    for(const auto v:catalog.value("groups").toArray()) {const auto a=v.toArray();if(a.size()==2)groups.append({a[0].toString(),a[1].toString()});}
    groups.append({"favorites",QString::fromUtf8("Yêu thích")});
    for(const auto& g:groups){auto* b=button(g.second,g.second,tabs);b->setCheckable(true);b->setChecked(g.first==activeGroup);
        QObject::connect(b,&QToolButton::clicked,panel,[key=g.first]{activeGroup=key;search->clear();queue("tab",key);renderTabs();renderTools();if(toolScroll)toolScroll->horizontalScrollBar()->setValue(0);});tabLayout->addWidget(b);}
    tabLayout->addStretch();tabLayout->activate();tabs->updateGeometry();
}
// SketchUp may wrap its Qt layout in a native top-level window, may hide
// the menu widget, and may have no Qt toolbars docked at the top. Do not
// assume the exact simulated-host hierarchy. Require a visible, model-sized
// Qt main window with SketchUp identity and genuine QMainWindow structure.
bool sketchupIdentity(const QString& s) {
    return s.contains(QStringLiteral("SketchUp"),Qt::CaseInsensitive);
}
#if defined(_WIN32)
HWND nativeRoot(QWidget* w) {
    if(!w) return nullptr;
    HWND id=reinterpret_cast<HWND>(w->effectiveWinId());
    if(!id||!IsWindow(id))return nullptr;
    HWND root=GetAncestor(id,GA_ROOT);
    DWORD pid=0; if(root)GetWindowThreadProcessId(root,&pid);
    return root&&pid==GetCurrentProcessId()?root:nullptr;
}
QString nativeTitle(HWND hwnd) {
    if(!hwnd)return {};
    wchar_t title[512]={};const int n=GetWindowTextW(hwnd,title,512);
    return n>0?QString::fromWCharArray(title,n):QString{};
}
#endif
QMainWindow* findHost() {
    QList<QMainWindow*> candidates, active, outer;
    int mainCount=0,visibleCount=0,largeCount=0,identityCount=0,structureCount=0;
    QWidget* activeRoot=QApplication::activeWindow();
    if(activeRoot)activeRoot=activeRoot->window();
#if defined(_WIN32)
    HWND foreground=GetForegroundWindow();
    HWND foregroundRoot=foreground?GetAncestor(foreground,GA_ROOT):nullptr;
#endif
    for(auto* w:QApplication::allWidgets()){
        auto* mw=qobject_cast<QMainWindow*>(w);
        if(!mw)continue;
        ++mainCount;
        QWidget* root=mw->window();
        if(!root||!root->isVisible()||!mw->isVisible()||root->isMinimized())continue;
        ++visibleCount;
        if(root->windowType()==Qt::Dialog||root->windowType()==Qt::Tool||root->windowType()==Qt::Popup||root->windowType()==Qt::SplashScreen)continue;
        if(mw->width()<480||mw->height()<300)continue;
        ++largeCount;
        bool identity=sketchupIdentity(mw->windowTitle())||sketchupIdentity(root->windowTitle())||
            sketchupIdentity(QString::fromLatin1(mw->metaObject()->className()))||sketchupIdentity(mw->objectName());
        bool activeMatch=(root==activeRoot);
#if defined(_WIN32)
        HWND hwnd=nativeRoot(mw);
        if(hwnd&&IsWindowVisible(hwnd)) {
            identity=identity||sketchupIdentity(nativeTitle(hwnd));
            activeMatch=activeMatch||(foregroundRoot&&hwnd==foregroundRoot);
        }
#endif
        if(!identity)continue;
        ++identityCount;
        bool structure=mw->centralWidget()||mw->menuWidget();
        for(auto* t:mw->findChildren<QToolBar*>()) {
            if(mw->toolBarArea(t)!=Qt::NoToolBarArea){structure=true;break;}
        }
        if(!structure)continue;
        ++structureCount;
        candidates.append(mw);
        if(activeMatch)active.append(mw);
        if(mw==root)outer.append(mw);
    }
    if(candidates.size()==1)return candidates.first();
    if(active.size()==1)return active.first();
    if(active.size()>1) {
        QList<QMainWindow*> activeOuter;
        for(auto* mw:active)if(outer.contains(mw))activeOuter.append(mw);
        if(activeOuter.size()==1)return activeOuter.first();
    }
    // Never guess by largest window alone. Report non-identifying counts so
    // the user can distinguish no Qt host from an ambiguous Qt host.
    status=QStringLiteral("SketchUp QMainWindow not resolved [Qt main=%1, visible=%2, large=%3, identity=%4, structure=%5, candidates=%6, active=%7]")
        .arg(mainCount).arg(visibleCount).arg(largeCount).arg(identityCount).arg(structureCount)
        .arg(candidates.size()).arg(active.size()).toUtf8();
    return nullptr;
}
void cleanup() {
    if(host&&bar){
        if(addedBreak&&firstBelow&&host->toolBarBreak(firstBelow))host->removeToolBarBreak(firstBelow);
        host->removeToolBar(bar);bar->hide();bar->deleteLater();
    }
    bar=nullptr;host=nullptr;firstBelow=nullptr;panel=nullptr;tabs=nullptr;toolRow=nullptr;search=nullptr;tabLayout=nullptr;toolLayout=nullptr;tabScroll=nullptr;toolScroll=nullptr;bottomRow=nullptr;compactButton=nullptr;iconOnlyButton=nullptr;iconsOnly=false;addedBreak=false;events.clear();
}
}
int art81_ribbon_attach(){
    if(!onUiThread())return fail("not on the existing Qt GUI thread");
    if(QByteArray(qVersion())!=QByteArray(QT_VERSION_STR))return fail("Qt runtime/build version mismatch");
    if(bar)return 1;
    if(QApplication::activeModalWidget())return fail("close modal dialog and retry");
    auto* mw=findHost();if(!mw)return 0;
    if(mw->findChild<QToolBar*>(NAME,Qt::FindDirectChildrenOnly))return fail("ribbon name already in use");
    QToolBar* anchor=nullptr; QToolBar* hiddenAnchor=nullptr;
    for(auto* t:mw->findChildren<QToolBar*>()) {
        if(mw->toolBarArea(t)!=Qt::TopToolBarArea||t->isFloating())continue;
        if(!t->isVisible()){if(!hiddenAnchor)hiddenAnchor=t;continue;}
        if(!anchor||t->geometry().top()<anchor->geometry().top()||(t->geometry().top()==anchor->geometry().top()&&t->geometry().left()<anchor->geometry().left()))anchor=t;
    }
    if(!anchor)anchor=hiddenAnchor;
    host=mw;firstBelow=anchor;bar=new QToolBar(QStringLiteral("81ART Ribbon"),mw);bar->setObjectName(NAME);
    bar->setAllowedAreas(Qt::TopToolBarArea);bar->setMovable(false);bar->setFloatable(false);bar->setContextMenuPolicy(Qt::PreventContextMenu);
    bar->setContentsMargins(0,0,0,0);darkSurface(bar);bar->setStyleSheet("QToolBar#ART81_NativeRibbon_2026{background:#191a1e;border:0;spacing:0;}");bar->setSizePolicy(QSizePolicy::Expanding,QSizePolicy::Fixed);
    panel=new QWidget(bar);panel->setObjectName("art81RibbonPanel");panel->setSizePolicy(QSizePolicy::Expanding,QSizePolicy::Fixed);panel->setFixedHeight(86);darkSurface(panel);
    panel->setStyleSheet("#art81RibbonPanel{background:#191a1e;color:#f4f4f7;} QLabel{color:#f4f4f7;} QToolButton{color:#f4f4f7;background:#25262c;border:1px solid #3b3d44;border-radius:4px;padding:4px;} QToolButton:checked{background:#49272d;border-bottom:2px solid #df3544;} QToolButton:hover{background:#383941;} QToolButton:disabled{color:#777982;} QToolButton[art81Favorite=\"true\"]{border:1px solid #d9ae58;} QToolButton[art81Active=\"true\"]{background:#49272d;border:1px solid #df3544;} QLineEdit{color:#f4f4f7;background:#25262c;border:1px solid #555861;padding:4px;} QScrollArea{background:#191a1e;border:0;} QWidget#art81TabsContent,QWidget#art81TabsViewport,QWidget#art81ToolsContent,QWidget#art81ToolsViewport,QWidget#art81BottomRow{background:#191a1e;border:0;}");
    auto* vertical=new QVBoxLayout(panel);vertical->setContentsMargins(7,4,7,4);vertical->setSpacing(3);
    auto* top=new QHBoxLayout();top->setContentsMargins(0,0,0,0);top->setSpacing(4);vertical->addLayout(top);
    auto* brand=new QLabel(QStringLiteral("81ART WORKSPACE"),panel);brand->setStyleSheet("color:#fff;background:#cf3448;border-radius:4px;padding:4px;font-weight:bold;");top->addWidget(brand);
    QWidget* tabsWidget=nullptr;QHBoxLayout* tabsRow=nullptr;tabScroll=addRail(top,panel,"art81Tabs",tabsWidget,tabsRow);tabs=tabsWidget;tabLayout=tabsRow;
    auto* settings=button(QString::fromUtf8("Tùy chỉnh"),QString::fromUtf8("Quản lý công cụ"),panel);QObject::connect(settings,&QToolButton::clicked,panel,[]{queue("manage");});top->addWidget(settings);
    auto* refresh=button(QString::fromUtf8("↻"),QString::fromUtf8("Làm mới"),panel);QObject::connect(refresh,&QToolButton::clicked,panel,[]{queue("refresh");});top->addWidget(refresh);
    iconOnlyButton=button(QString::fromUtf8("Chỉ icon"),QString::fromUtf8("Chỉ hiện icon công cụ"),panel);
    iconOnlyButton->setObjectName("art81IconOnly");iconOnlyButton->setCheckable(true);iconOnlyButton->setMinimumHeight(28);
    QObject::connect(iconOnlyButton,&QToolButton::clicked,panel,[](bool checked){setIconOnly(checked);renderTools();queue("icons_only",checked?"yes":"no");});
    top->addWidget(iconOnlyButton);
    compactButton=button(QString::fromUtf8("▲"),QString::fromUtf8("Thu gọn thanh công cụ"),panel);
    compactButton->setObjectName("art81Compact");compactButton->setCheckable(true);compactButton->setFixedWidth(28);compactButton->setMinimumHeight(28);
    QObject::connect(compactButton,&QToolButton::clicked,panel,[](bool checked){setCompact(checked);queue("compact",checked?"yes":"no");});
    top->addWidget(compactButton);
    bottomRow=new QWidget(panel);bottomRow->setObjectName("art81BottomRow");darkSurface(bottomRow);
    auto* bottom=new QHBoxLayout(bottomRow);bottom->setContentsMargins(0,0,0,0);bottom->setSpacing(4);vertical->addWidget(bottomRow,1);
    QWidget* toolsWidget=nullptr;QHBoxLayout* toolsRow=nullptr;toolScroll=addRail(bottom,bottomRow,"art81Tools",toolsWidget,toolsRow);toolRow=toolsWidget;toolLayout=toolsRow;
    search=new QLineEdit(bottomRow);search->setPlaceholderText(QString::fromUtf8("Tìm công cụ…"));search->setMaximumWidth(152);QObject::connect(search,&QLineEdit::textChanged,panel,[](const QString&){renderTools();});bottom->addWidget(search);
    bar->addWidget(panel);
    if(anchor) {
        mw->insertToolBar(anchor,bar);
        if(!mw->toolBarBreak(anchor)){mw->insertToolBarBreak(anchor);addedBreak=true;}
    } else {
        // No existing top toolbar: let Qt reserve its first top row.
        mw->addToolBar(Qt::TopToolBarArea,bar);
    }
    bar->show();if(mw->toolBarArea(bar)!=Qt::TopToolBarArea||bar->isFloating()){cleanup();return fail("Qt did not attach Ribbon to top area");}
    QObject::connect(qApp,&QCoreApplication::aboutToQuit,bar,[]{cleanup();});
    setIconOnly(catalog.value("icons_only").toBool(false));renderTabs();renderTools();setCompact(catalog.value("compact").toBool(false));status="attached; awaiting native geometry acceptance test";return 1;
}
int art81_ribbon_set_catalog(const char* utf8,int bytes){
    if(!onUiThread()||!bar||!utf8||bytes<=0||bytes>LIMIT)return fail("invalid catalog request");
    QJsonParseError err;const auto input=QJsonDocument::fromJson(QByteArray(utf8,bytes),&err);if(err.error!=QJsonParseError::NoError||!input.isObject())return fail("invalid JSON");
    const auto data=input.object();if(!data.value("tools").isArray()||data.value("tools").toArray().size()>200||!data.value("groups").isArray()||data.value("groups").toArray().size()>20)return fail("invalid catalog shape");
    catalog=data;const QString selected=catalog.value("tab").toString();const bool changed=!selected.isEmpty()&&selected!=activeGroup;if(!selected.isEmpty())activeGroup=selected;setIconOnly(catalog.value("icons_only").toBool(false));renderTabs();renderTools();if(changed&&toolScroll)toolScroll->horizontalScrollBar()->setValue(0);setCompact(catalog.value("compact").toBool(false));return 1;
}
int art81_ribbon_poll(char* out,int cap){
    if(!onUiThread()||!bar)return -1;if(events.isEmpty())return 0;const int n=writeBytes(events.head(),out,cap);if(n>0)events.dequeue();return n;
}
int art81_ribbon_detach(){if(!onUiThread())return fail("not on Qt GUI thread");cleanup();status="detached";return 1;}
int art81_ribbon_status(char* out,int cap){return writeBytes(status,out,cap);}

