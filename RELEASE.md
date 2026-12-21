# 2.1 · Build 59 · Release checks

The Community workflow builds an ad hoc signed test artifact for maintainers. It does not publish releases. Verify the exact commit in Actions. Check hashes, distribution rights and a clean Mac before publishing. An arm64 compile alone does not verify game compatibility. Test M1, M2 and M4 separately. Keep the private kit off GitHub. Apple notarization is pending.

For internal builds only, bash package.sh requires the private kit. bash build-local.sh can rebuild using an existing compatible private app. For the public checkout run bash build-community.sh.
