# GitHub Actionsでの自動ビルド設定

## 🚀 最速ビルド方法（5-10分）

GitHub Actionsを使うとx86_64ネイティブ環境でビルドできるため、Apple Silicon Macでのエミュレーションより大幅に高速です。

### ステップ1: GitHubリポジトリ作成

1. https://github.com/new にアクセス
2. リポジトリ名: `miles-deep-docker` など任意の名前
3. Public または Private を選択
4. **「Initialize this repository with a README」のチェックは外す**
5. 「Create repository」をクリック

### ステップ2: ローカルをGitHubにプッシュ

```bash
# すでにgit initとcommitは完了しているので、リモートを追加
git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO_NAME.git

# プッシュ（GitHubのユーザー名とリポジトリ名を置き換えてください）
git branch -M main
git push -u origin main
```

**注意**: pushには認証が必要です。以下のいずれかの方法で認証してください：
- Personal Access Token (PAT): https://github.com/settings/tokens で作成
- GitHub CLI: `gh auth login` を実行
- SSH: `git remote set-url origin git@github.com:YOUR_USERNAME/YOUR_REPO_NAME.git`

### ステップ3: GitHub Actionsを手動実行

1. GitHubリポジトリページで「Actions」タブをクリック
2. 「Build miles-deep Docker Image」ワークフローを選択
3. 「Run workflow」ボタンをクリック
4. ドロップダウンから「main」ブランチを選択
5. 「Run workflow」を実行

### ステップ4: ビルド完了を待つ（5-10分）

ワークフローが完了したら：
1. 「Summary」ページに移動
2. 「Artifacts」セクションから `miles-deep-docker-image` をダウンロード
3. ダウンロードしたzipを解凍

### ステップ5: イメージをロード

```bash
# ダウンロードしたファイルがあるディレクトリで
gunzip -c miles-deep-image.tar.gz | docker load
```

## 📊 ビルド時間の比較

| 方法 | 環境 | 時間 | メリット |
|------|------|------|---------|
| **GitHub Actions** | x86_64 (2コア) | **5-10分** | 最速・並列度制限なし |
| **ローカル並列** | ARM64エミュレーション | 15-30分 | インターネット不要 |
| **ローカル単一** | ARM64エミュレーション | 30-60分 | シンプル |

## 🔄 自動ビルドの設定

`.github/workflows/build-docker.yml` を編集して、push時に自動ビルドすることもできます：

```yaml
on:
  push:
    branches:
      - main
  pull_request:
```

これで`main`ブランチへのpushやPRで自動的にビルドが実行されます。

## 💡 Tips

- **プライベートリポジトリ**でも無料枠で月2,000分まで利用可能
- **Artifactの保持期間**はデフォルト7日間（設定変更可能）
- ビルドが失敗した場合はログを確認してエラー箇所を特定
